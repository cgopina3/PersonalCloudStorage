#!/usr/bin/env python3
"""
Private Cloud Gateway - Bridge Component
Handles Google Drive API authentication and Rclone configuration.
"""

import os
import subprocess
import json
import sys
from pathlib import Path

def run_command(cmd, cwd=None):
    """Run a shell command and return output."""
    try:
        result = subprocess.run(cmd, shell=True, cwd=cwd, capture_output=True, text=True, check=True)
        return result.stdout.strip()
    except subprocess.CalledProcessError as e:
        print(f"Error running command: {cmd}")
        print(f"Error: {e.stderr}")
        return None

def setup_google_drive_remote():
    """Configure Rclone remote for Google Drive."""
    print("Setting up Google Drive remote in Rclone...")
    print("Follow the prompts to authenticate with Google.")

    # Run rclone config for Google Drive
    cmd = 'rclone config create gdrive drive'
    result = run_command(cmd)
    if result is None:
        print("Failed to configure Google Drive remote.")
        return False

    print("Google Drive remote configured successfully.")
    return True

def setup_crypt_remote():
    """Configure Rclone crypt remote for encrypted storage."""
    print("Setting up encrypted crypt remote...")

    vault_path = Path(__file__).parent.parent / "vault" / "data"
    vault_path.mkdir(parents=True, exist_ok=True)

    # Create crypt config
    crypt_config = f"""
[gdrive_crypt]
type = crypt
remote = gdrive:
filename_encryption = standard
directory_name_encryption = true
password = YOUR_MASTER_PASSWORD_HERE
password2 = YOUR_MASTER_PASSWORD_HERE
"""

    config_path = Path.home() / ".config" / "rclone" / "rclone.conf"
    config_path.parent.mkdir(parents=True, exist_ok=True)

    # Read existing config
    existing_config = ""
    if config_path.exists():
        with open(config_path, 'r') as f:
            existing_config = f.read()

    # Append crypt config
    with open(config_path, 'w') as f:
        f.write(existing_config + crypt_config)

    print("Crypt remote configured. Remember to set your master password!")
    print("Edit the rclone.conf file and replace YOUR_MASTER_PASSWORD_HERE with your actual password.")
    return True

def test_connection():
    """Test the Rclone connection."""
    print("Testing Rclone connection...")
    cmd = 'rclone ls gdrive_crypt: --max-depth 1'
    result = run_command(cmd)
    if result is not None:
        print("Connection successful!")
        return True
    else:
        print("Connection failed. Check your configuration.")
        return False

def main():
    print("Private Cloud Gateway - Bridge Setup")
    print("=" * 40)

    if not setup_google_drive_remote():
        sys.exit(1)

    if not setup_crypt_remote():
        sys.exit(1)

    if not test_connection():
        sys.exit(1)

    print("\nBridge setup complete!")
    print("You can now proceed to set up the Vault and Gateway components.")

if __name__ == "__main__":
    main()