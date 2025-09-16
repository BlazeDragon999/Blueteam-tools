#!/bin/bash

# Configuration
PORT=2222
LOG_FILE="ssh_honeypot.log"

# Function to handle each connection
handle_connection() {
    # Send the SSH banner immediately
    echo "SSH-2.0-OpenSSH_8.9p1 Ubuntu-3ubuntu0.1"

    # Prompt for username and read it
    echo -n "login: "
    read -r username

    # Prompt for password and read it
    echo -n "Password: "
    read -r password

    # Simulate a slow authentication check
    sleep 2

    # Always fail the login
    echo "Permission denied, please try again."
    # Log the attempt with a timestamp
    echo "$(date): Login attempt - Username: $username, Password: $password" >> "$LOG_FILE"
}

export -f handle_connection
export LOG_FILE

echo "[+] Starting fake SSH honeypot on port $PORT. Logging to $LOG_FILE"

# Create a temporary named pipe in /tmp directory (more reliable)
TEMP_PIPE="/tmp/ssh_honeypot_$$.fifo"  # $$ adds the current process ID to make it unique

# Clean up any existing pipe first (in case previous run didn't clean up)
if [ -p "$TEMP_PIPE" ]; then
    echo "Found existing pipe. Cleaning up: $TEMP_PIPE"
    rm -f "$TEMP_PIPE"
fi

# Create the named pipe
echo "Creating named pipe: $TEMP_PIPE"
if ! mkfifo "$TEMP_PIPE"; then
    echo "Error: Failed to create named pipe at $TEMP_PIPE"
    echo "Check if you have permission to create files in /tmp/"
    exit 1
fi

# Cleanup function to remove the pipe when script exits
cleanup() {
    echo "Cleaning up pipe: $TEMP_PIPE"
    rm -f "$TEMP_PIPE"
    echo "Honeypot shut down. Goodbye!"
    exit 0
}

# Set trap to call cleanup on script exit (Ctrl+C) or any error
trap cleanup EXIT INT TERM

# Main loop: keep listening for connections
echo "Honeypot is now active. Waiting for connections..."
while true; do
    # Use netcat to listen
    # Try different netcat syntax if needed:
    # Option 1: nc -l -p "$PORT" -v -k
    # Option 2: nc -l -v -k "$PORT"
    nc -l -p "$PORT" -v -k < "$TEMP_PIPE" | /bin/bash -c 'handle_connection' > "$TEMP_PIPE"
    
    # If netcat exits, pause briefly before restarting (in case of errors)
    sleep 1
done
