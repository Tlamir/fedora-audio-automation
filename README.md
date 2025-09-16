# My Fedora Audio Automation

I got tired of manually switching between my Logitech 2.1 speakers and 3.5mm headphones every time I boot up. Built this to automatically switch based on time.

Perfect example of spending hours automating something that takes 0.5 seconds to do manually. But hey, now it's automated!

## What it does for my setup

My script automatically switches between my audio devices when I log in:

- **Daytime (10:00 AM - 12:00 AM/Midnight)**: Uses my Logitech 2.1 speakers (connected via DisplayPort to display)
- **Nighttime (12:01 AM - 9:59 AM)**: Uses my 3.5mm headphones for quiet late-night sessions

No more forgetting to switch and accidentally blasting music through speakers at 2 AM. The script runs once at login and just works.

## What it does for my setup

My script automatically switches between my audio devices when I log in:

- **Daytime (10:00 AM - 12:00 AM/Midnight)**: Uses my Dell display speakers (connected via DisplayPort)
- **Nighttime (12:01 AM - 9:59 AM)**: Uses my analog headphones for quiet late-night sessions

No more forgetting to switch and accidentally blasting music through speakers at 2 AM. The script runs once at login and just works.

## Setup Instructions

### 1. Download and Install the Script

```bash
# Create the local bin directory if it doesn't exist
mkdir -p ~/.local/bin

# Copy the script to the bin directory
cp startup-automation.sh ~/.local/bin/

# Make it executable
chmod +x ~/.local/bin/startup-automation.sh
```

### 2. Configure Your Audio Devices

First, identify your audio device names:

```bash
# List available audio devices
pactl list short sinks
```

Edit the script to match your specific audio devices:

```bash
nvim ~/.local/bin/startup-automation.sh
```

Update these variables with your device identifiers:
```bash
HDMI_DEVICE="your-display-speakers-device-name"
ANALOG_DEVICE="your-headphones-device-name"
```

### 3. Set Up Automatic Login Execution

The script needs to run automatically when you log in.

#### GNOME Startup Applications

1. Open "Startup Applications" from your applications menu
2. Click "Add"
3. Fill in the details:
   - **Name**: `Audio Automation`
   - **Command**: `/home/yourusername/.local/bin/startup-automation.sh`
   - **Comment**: `Switches audio devices based on time`
4. Click "Save"

#### Alternative: Desktop Entry Method

```bash
mkdir -p ~/.config/autostart

cat > ~/.config/autostart/audio-automation.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=Audio Automation
Comment=Automatically switch audio devices based on time
Exec=%h/.local/bin/startup-automation.sh
Terminal=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
StartupNotify=false
EOF
```

### 4. Test the Setup

Test the script manually:

```bash
~/.local/bin/startup-automation.sh
```

Check the logs:

```bash
tail -f ~/.config/startup-automation.log
```
