#!/bin/bash

# Smart Login Audio Automation Script for Fedora
# Author: User
# Description: Automatically switches audio devices based on time ONLY at login/boot

# Configuration
LOG_FILE="$HOME/.config/startup-automation.log"
LOCK_FILE="/tmp/startup-automation-$USER.lock"

# Your audio device identifiers
HDMI_DEVICE="alsa_output.pci-0000_09_00.1.hdmi-stereo-extra1" # Dell Display Speakers (DisplayPort)
ANALOG_DEVICE="alsa_output.pci-0000_0b_00.4.analog-stereo"                # Headphones (analog)

# Create config directory if it doesn't exist
mkdir -p "$HOME/.config"

# Logging function
log_message() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

# Check if script is already running
if [ -f "$LOCK_FILE" ]; then
  log_message "Script already running, exiting"
  exit 0
fi

# Create lock file
touch "$LOCK_FILE"
trap 'rm -f "$LOCK_FILE"' EXIT

log_message "=== LOGIN AUDIO AUTOMATION STARTED ==="
log_message "🏠 User logged in, running audio automation"

# Function to wait for real audio devices
wait_for_audio_devices() {
  local max_attempts=15
  local attempt=1

  log_message "⏳ Waiting for audio devices to be available..."

  while [ $attempt -le $max_attempts ]; do
    # Check if PipeWire/PulseAudio is responding
    if pactl info >/dev/null 2>&1; then
      # Get available sinks
      local sinks=$(pactl list short sinks 2>/dev/null)

      # Check if our specific devices are available
      if echo "$sinks" | grep -q "$HDMI_DEVICE" && echo "$sinks" | grep -q "$ANALOG_DEVICE"; then
        log_message "✓ Both audio devices found (attempt $attempt)"
        return 0
      fi

      # If only dummy devices, keep waiting
      if echo "$sinks" | grep -q "auto_null" && ! echo "$sinks" | grep -q "alsa_output"; then
        log_message "⏳ Only dummy devices available (attempt $attempt/$max_attempts)"
      else
        log_message "⏳ Some devices available but not our target devices (attempt $attempt/$max_attempts)"
      fi
    else
      log_message "⏳ Audio system not ready (attempt $attempt/$max_attempts)"
    fi

    sleep 3
    attempt=$((attempt + 1))
  done

  log_message "⚠️  Timeout waiting for audio devices after $max_attempts attempts"
  return 1
}

# Function to get current default sink
get_default_sink() {
  pactl info 2>/dev/null | grep "Default Sink:" | awk '{print $3}'
}

# Function to show current audio status
show_audio_status() {
  log_message "📊 Current audio status:"
  local default_sink=$(get_default_sink)
  log_message "   Default device: $default_sink"

  pactl list short sinks 2>/dev/null | while read line; do
    local name=$(echo "$line" | awk '{print $2}')
    local status=$(echo "$line" | awk '{print $6}')

    if [ "$name" = "$HDMI_DEVICE" ]; then
      log_message "   🔊 HDMI Speakers: $status $([ "$name" = "$default_sink" ] && echo "(DEFAULT)")"
    elif [ "$name" = "$ANALOG_DEVICE" ]; then
      log_message "   🎧 Analog Headphones: $status $([ "$name" = "$default_sink" ] && echo "(DEFAULT)")"
    fi
  done
}

# Function to switch audio device
switch_audio_device() {
  local target_device=$1
  local device_type=$2

  log_message "🔄 Switching to $device_type: $target_device"

  # Verify device exists
  if ! pactl list short sinks 2>/dev/null | grep -q "$target_device"; then
    log_message "❌ Device $target_device not found!"
    return 1
  fi

  # Set default sink
  if pactl set-default-sink "$target_device" 2>/dev/null; then
    log_message "✓ Successfully set default sink to $device_type"

    # Move all active audio streams to new device
    local stream_count=0
    pactl list short sink-inputs 2>/dev/null | while read stream; do
      local stream_id=$(echo "$stream" | awk '{print $1}')
      if [ -n "$stream_id" ]; then
        pactl move-sink-input "$stream_id" "$target_device" 2>/dev/null && stream_count=$((stream_count + 1))
      fi
    done

    # Verify the switch
    local new_default=$(get_default_sink)
    if [ "$new_default" = "$target_device" ]; then
      log_message "✅ Successfully switched to $device_type"

      # Show desktop notification if available
      if command -v notify-send >/dev/null 2>&1 && [ -n "$DISPLAY" ]; then
        notify-send "🔊 Audio Switched" "Now using: $device_type" -t 4000 2>/dev/null || true
      fi
      return 0
    else
      log_message "❌ Switch verification failed"
      return 1
    fi
  else
    log_message "❌ Failed to set default sink"
    return 1
  fi
}

# Main audio automation logic
run_audio_automation() {
  local current_hour=$(date +%H)
  local current_time=$(date '+%H:%M')
  local current_default=$(get_default_sink)

  # Convert to integer (remove leading zeros)
  current_hour=$((10#$current_hour))

  log_message "⏰ Current time: $current_time (hour: $current_hour)"

  # Show current audio status
  show_audio_status

  # Determine correct device based on time
  local target_device=""
  local target_name=""

  # Time logic: 10 AM (10) to 12 AM/Midnight (00) = Speakers, Otherwise = Headphones
  # Note: 12 AM is hour 0, so we need to handle the wrap-around
  if [ $current_hour -ge 10 ] || [ $current_hour -eq 0 ]; then
    target_device="$HDMI_DEVICE"
    target_name="Speakers (Dell Display)"
    if [ $current_hour -eq 0 ]; then
      log_message "🌅 Late evening (midnight hour): Should use speakers"
    else
      log_message "🌅 Daytime hours (10 AM - 12 AM): Should use speakers"
    fi
  else
    target_device="$ANALOG_DEVICE"
    target_name="Headphones (Analog)"
    log_message "🌙 Early morning hours (12 AM - 10 AM): Should use headphones"
  fi

  # Check if already using correct device
  if [ "$current_default" = "$target_device" ]; then
    log_message "✅ Already using correct device: $target_name"
    log_message "💡 No switch needed"
    return 0
  fi

  # Switch to target device
  log_message "🔄 Need to switch to: $target_name"
  if switch_audio_device "$target_device" "$target_name"; then
    log_message "🎉 Audio automation completed successfully!"
    return 0
  else
    log_message "💥 Audio automation failed!"
    return 1
  fi
}

# Main execution
main() {
  # Check if audio system is available
  if ! command -v pactl >/dev/null 2>&1; then
    log_message "❌ ERROR: pactl not found. PipeWire/PulseAudio not installed?"
    exit 1
  fi

  # Wait for login environment to be fully ready
  log_message "⏳ Waiting for desktop environment..."
  sleep 5

  # Wait for audio devices to be available
  if ! wait_for_audio_devices; then
    log_message "💥 Failed to find audio devices, aborting"
    exit 1
  fi

  # Run the audio automation
  run_audio_automation

  log_message "=== LOGIN AUDIO AUTOMATION FINISHED ==="
}

# Run main function
main

# Future automations can be added here:
# - Network setup
# - Display configuration
# - Application startup
# etc.
