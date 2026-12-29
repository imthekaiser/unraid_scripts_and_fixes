#!/bin/bash

# Define the destination directories, or just 1. Here we copy to another mounted USB and also to a share
DESTINATIONS=("/mnt/disks/usbbk" "/mnt/user/backups/unraid_usb")

# folders to exclude, add/remove as needed
EXCLUDE=(--exclude=**/.git/ --exclude=**/.vscode/ --exclude=**/.vscode-server/ --exclude=/logs/)

### End User Coinfig ###
# Define source directory
SRC="/boot"

# A failed tar must count as a failure, not only a failed xz
set -o pipefail
FAILED=0

# Loop over each destination
for DEST in "${DESTINATIONS[@]}"; do
    # Unraid itself runs from memory. If the stick or the array is not mounted, the destination is only a
    # folder in memory, and the backup would be gone after a reboot. Check the nearest folder that exists.
    EXISTING="$DEST"
    while [ ! -d "$EXISTING" ]; do EXISTING=$(dirname "$EXISTING"); done
    case "$(stat -f -c %T "$EXISTING")" in
        ""|tmpfs|ramfs|rootfs|overlayfs)
            echo "ERROR: $DEST is not on a mounted disk. Nothing was copied there."
            FAILED=1
            continue
            ;;
    esac

    # Create a timestamp
    TIMESTAMP=$(date +"%Y-%m-%d--%H-%M-%S")

    # Backup directory path
    BACKUP_DIR="$DEST/backup_versions/$TIMESTAMP"

    # Options/flags for rsync. Owner and group are left out: the Unraid stick has none to keep, and a
    # FAT stick as the destination refuses them, which would make every run look like a failed copy.
    RSYNC_FLAGS=(-rptDv --no-links --backup --backup-dir="$BACKUP_DIR")

    # Perform rsync backup
    if ! rsync "${RSYNC_FLAGS[@]}" "${EXCLUDE[@]}" "$SRC/" "$DEST/"; then
        echo "ERROR: the copy to $DEST is not complete."
        FAILED=1
    fi

    # Check if the backup directory has files
    if [ -d "$BACKUP_DIR" ] && [ "$(ls -A "$BACKUP_DIR")" ]; then
        # Compress the old versions, and remove the uncompressed folder only when that worked
        if tar -cf - -C "$BACKUP_DIR" . | xz -9 > "$BACKUP_DIR.tar.xz"; then
            rm -rf "$BACKUP_DIR"
        else
            echo "ERROR: could not compress $BACKUP_DIR. The old versions stay in that folder."
            rm -f "$BACKUP_DIR.tar.xz"
            FAILED=1
        fi
    else
        # Remove the potentially empty backup directory
        rmdir "$BACKUP_DIR" 2>/dev/null
        echo "No files were changed, so no backup was created in $DEST."
    fi
done

if [ "$FAILED" -ne 0 ]; then
    echo "------------------------Finished with errors, see above!----------------------------"
    exit 1
fi
echo "------------------------Rsync Done!----------------------------"
