#!/bin/bash
#set -x
#
# Main Variables
#
####################
#
#Unraid notifications during process (sent to Unraid gui etc)
notification_type="error"  # set to "all" for both success & failure, to "error"for only failure or "none" for no notices to be sent.
notify_tune="no"  # as well as a notifiction, if sucessful it will play the Mario "achievment tune" or failure StarWars imperial march tune on beep speaker!
                   # sometimes good to have an audiable notification!! Set to "no" for silence. (this function your server needs a beep speaker)
#
####################
# Source for snapshotting and/or replication
source_pool="cpool"  #this is the zpool in which your source dataset resides (note the does NOT start with /mnt/)
source_dataset="admin"   #this is the name of the dataset you want to snapshot and/or replicate
                                #If using auto snapshots souce pool CAN NOT contain spaces. This is because sanoid config doesnt handle them
#
####################
#
#zfs snapshot settings
autosnapshots="yes" # set to "yes" to have script auto snapshot your source dataset. Set to "no" to skip snapshotting.
#
#Source snapshot retention policy (default below works well, but change to suit)
snapshot_hours="0"
snapshot_days="7"
snapshot_weeks="4"
snapshot_months="12"
snapshot_years="1"
#
# Destination snapshot retention policy. Defaults to the source retention policy,
# but can be changed independently if you want longer or shorter retention on backup storage.
destination_snapshot_hours="0"
destination_snapshot_days="7"
destination_snapshot_weeks="4"
destination_snapshot_months="12"
destination_snapshot_years="3"
#
####################
#
# remote server variables (leave as is (set to "no") if not backing up to another server)
destination_remote="no" # set to "no" for local backup to "yes" for a remote backup (remote location should be accessable paired with ssh with shared keys)
remote_user="root"  #remote user (an Unraid server will be root)
remote_server="10.1.1.10" #remote servers name or ip
#
####################
#
### replication settings
#
replication="zfs"   #this is set to the method for how you want to have the sourcedataset replicated - "zfs" , "rsync" or "none"
#
##########
# zfs replication variables. You do NOT need these if replication set to "rsync" or "none"
destination_pool="disk22"  #this is the zpool in which your destination dataset will be created
parent_destination_dataset="backup_tower" #this is the parent dataset in which a child dataset will be created containing the replicated data (zfs replication)
# For ZFS replication syncoid is used. The below variable sets some options for that.
# "strict-mirror" Strict mirroring that both mirrors the source and repairs mismatches (uses --force-delete flag).This will delete snapshots in the destination which are not in the source.
# "basic" Basic replication without any additional flags will not delete snapshots in destination if not in the source
syncoid_mode="basic"
# Optional Advanced flags for syncoid send and receive options. Leave empty or customize for your dataset and cold storage requirements
syncoid_send_options="" # --sendoptions=w is useful for encrypted datasets and sends raw encrypted dataset
syncoid_receive_options="" # set recordsize & compression at destination to the max with --recvoptions=o recordsize=1M o compression=zstd-19 Must consider this when restoring, as may want to change that back
#
##########
#
# rsync replication variables. You do not need these if replication set to zfs or no
parent_destination_folder="/mnt/user/rsync_backup" # This is the parent directory in which a child directory will be created containing the replicated data (rsync)
rsync_type="incremental" # set to "incremental" for dated incremental backups or "mirror" for mirrored backups
#
####################################################################################################
#
#Advanced variables you do not need to change these.
source_path="$source_pool"/"$source_dataset"
zfs_destination_path="$destination_pool"/"$parent_destination_dataset"/"$source_pool"_"$source_dataset"
destination_rsync_location="$parent_destination_folder"/"$source_pool"_"$source_dataset"
sanoid_config_dir="/mnt/user/system/sanoid/"
sanoid_config_complete_path="$sanoid_config_dir""$source_pool"_"$source_dataset"/
destination_sanoid_config_complete_path="$sanoid_config_dir""$source_pool"_"$source_dataset"_destination/
#
####################
#
# This function is to send messages to Unraid gui etc
#
unraid_notify() {
    local message="$1"
    local flag="$2"
    #
    # Check the notification_type variable
    if [[ "$notification_type" == "none" ]]; then
        return 0  # Exit the function if notification_type is set to 'none'
    fi
    #
    # If notification_type is set to 'error' and the flag is 'success', exit the function
    if [[ "$notification_type" == "error" && "$flag" == "success" ]]; then
        return 0  # Do not process success messages
    fi
    #
    # Determine the severity of the message based on the flag it received
    local severity
if [[ "$flag" == "success" ]]; then
    severity="normal"
    # Play success tune based on the value of 'notify_tune' and 'tune'
    if [[ "$notify_tune" == "yes" ]]; then
        if [[ "$tune" == "2" ]]; then
        # plays the old nokia ring tone (only used on snapshot sucess)
            beep -l 150 -f 1318.51022765 -n -l 150 -f 1174.65907167 -n -l 270 -f 739.988845423 -n -l 240 -f 830.60939516 -n -l 120 -f 1108.73052391 -n -l 150 -f 987.766602512 -n -l 270 -f 587.329535835 -n -l 240 -f 659.255113826 -n -l 150 -f 987.766602512 -n -l 120 -f 880.0 -n -l 270 -f 554.365261954 -n -l 240 -f 659.255113826 -n -l 1050 -f 880.0
        tune="1"
        else
        # plays the Mario achievement tune !! this is the main sucess tune used
            beep -f 130 -l 100 -n -f 262 -l 100 -n -f 330 -l 100 -n -f 392 -l 100 -n -f 523 -l 100 -n -f 660 -l 100 -n -f 784 -l 300 -n -f 660 -l 300 -n -f 146 -l 100 -n -f 262 -l 100 -n -f 311 -l 100 -n -f 415 -l 100 -n -f 523 -l 100 -n -f 622 -l 100 -n -f 831 -l 300 -n -f 622 -l 300 -n -f 155 -l 100 -n -f 294 -l 100 -n -f 349 -l 100 -n -f 466 -l 100 -n -f 588 -l 100 -n -f 699 -l 100 -n -f 933 -l 300 -n -f 933 -l 100 -n -f 933 -l 100 -n -f 933 -l 100 -n -f 1047 -l 400
        fi
    fi
    else
        severity="warning"
        # Play failure tune if notify_tune is set to 'yes'
        if [[ "$notify_tune" == "yes" ]]; then
        # plays the Starwars imperial march tune !!
            beep -l 350 -f 392 -D 100 -n -l 350 -f 392 -D 100 -n -l 350 -f 392 -D 100 -n -l 250 -f 311.1 -D 100 -n -l 25 -f 466.2 -D 100 -n -l 350 -f 392 -D 100 -n -l 250 -f 311.1 -D 100 -n -l 25 -f 466.2 -D 100 -n -l 700 -f 392 -D 100 -n -l 350 -f 587.32 -D 100 -n -l 350 -f 587.32 -D 100 -n -l 350 -f 587.32 -D 100 -n -l 250 -f 622.26 -D 100 -n -l 25 -f 466.2 -D 100 -n -l 350 -f 369.99 -D 100 -n -l 250 -f 311.1 -D 100 -n -l 25 -f 466.2 -D 100 -n -l 700 -f 392 -D 100 -n -l 350 -f 784 -D 100 -n -l 250 -f 392 -D 100 -n -l 25 -f 392 -D 100 -n -l 350 -f 784 -D 100 -n -l 250 -f 739.98 -D 100 -n -l 25 -f 698.46 -D 100 -n -l 25 -f 659.26 -D 100 -n -l 25 -f 622.26 -D 100 -n -l 50 -f 659.26 -D 400 -n -l 25 -f 415.3 -D 200 -n -l 350 -f 554.36 -D 100 -n -l 250 -f 523.25 -D 100 -n -l 25 -f 493.88 -D 100 -n -l 25 -f 466.16 -D 100 -n -l 25 -f 440 -D 100 -n -l 50 -f 466.16 -D 400 -n -l 25 -f 311.13 -D 200 -n -l 350 -f 369.99 -D 100 -n -l 250 -f 311.13 -D 100 -n -l 25 -f 392 -D 100 -n -l 350 -f 466.16 -D 100 -n -l 250 -f 392 -D 100 -n -l 25 -f 466.16 -D 100 -n -l 700 -f 587.32
       fi
    fi
    #
    # Call the Unraid notification script
    /usr/local/emhttp/webGui/scripts/notify -s "Backup Notification" -d "$message" -i "$severity"
}
#
####################
#
# This function performs pre-run checks.
pre_run_checks() {
  # check for essential utilities
  if [ ! -x "$(which zfs)" ]; then
    msg='ZFS utilities are not found. This script is meant for Unraid 6.12 or above (which includes ZFS support). Please ensure you are using the correct Unraid version.'
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi
  #
  if [ ! -x /usr/local/sbin/sanoid ]; then
    msg='Sanoid is not found or not executable. Please install Sanoid and try again.'
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi
  #
  if [ "$replication" = "zfs" ] && [ ! -x /usr/local/sbin/syncoid ]; then
    msg='Syncoid is not found or not executable. Please install Syncoid plugin and try again.'
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi
  #
  # check if the dataset and pool exist
  if ! zfs list -H "${source_path}" &>/dev/null; then
    msg="Error: The source dataset '${source_dataset}' does not exist."
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi
  #
  # check if autosnapshots is set to "yes" and source_dataset has a space in its name
  if [[ "${autosnapshots}" == "yes" && "${source_dataset}" == *" "* ]]; then
    msg="Error: Autosnapshots is enabled and the source dataset name '${source_dataset}' contains spaces. Rename the dataset without spaces and try again. This is because although ZFS does support spaces in dataset names sanoid config file doesnt parse them correctly"
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi
  #
  local used
  used=$(zfs get -H -o value used "${source_path}")
  if [[ ${used} == 0B ]]; then
    msg="The source dataset '${source_path}' is empty. Nothing to replicate."
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi
  #
  if [ "$destination_remote" = "yes" ]; then
    echo "Replication target is a remote server. I will check it is available..."
    # Attempt an SSH connection. If it fails, print an error message and exit.
    if ! ssh -o BatchMode=yes -o ConnectTimeout=5 "${remote_user}@${remote_server}" echo 'SSH connection successful' &>/dev/null; then
      msg='SSH connection failed. Please check your remote server details and ensure ssh keys are exchanged.'
      echo "$msg"
      unraid_notify "$msg" "failure"
      exit 1
    fi
    if [ "$replication" = "zfs" ]; then
      if ! ssh "${remote_user}@${remote_server}" '[ -x /usr/local/sbin/sanoid ] && [ -f /etc/sanoid/sanoid.defaults.conf ]' &>/dev/null; then
        msg='Sanoid or sanoid.defaults.conf was not found on the remote destination server. Install Sanoid on the destination before enabling destination pruning.'
        echo "$msg"
        unraid_notify "$msg" "failure"
        exit 1
      fi
    fi
  else
    echo "Replication target is a local/same server."
  fi
  #
  # check script configuration variables
  if [ "$replication" != "zfs" ] && [ "$replication" != "rsync" ] && [ "$replication" != "none" ]; then
    msg="$replication is not a valid replication method. Please set it to either 'zfs', 'rsync', or 'none'."
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi

  if [ "$autosnapshots" != "yes" ] && [ "$autosnapshots" != "no" ]; then
    msg="The 'autosnapshots' variable is not set to a valid value. Please set it to either 'yes' or 'no'."
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi
  #
  if [ "$destination_remote" != "yes" ] && [ "$destination_remote" != "no" ]; then
    msg="The 'destination_remote' variable is not set to a valid value. Please set it to either 'yes' or 'no'."
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi
  #
  if [ "$destination_remote" = "yes" ]; then
    if [ -z "$remote_user" ] || [ -z "$remote_server" ]; then
      msg="The 'remote_user' and 'remote_server' must be set when 'destination_remote' is set to 'yes'."
      echo "$msg"
      unraid_notify "$msg" "failure"
      exit 1
    fi
  fi
  #
  if [ "$replication" = "none" ] && [ "$autosnapshots" = "no" ]; then
    msg='Both replication and autosnapshots are set to "none". Please configure them so that the script can perform some work.'
    echo "$msg"
    unraid_notify "$msg" "failure"
    exit 1
  fi
  #
  if [ "$replication" = "rsync" ]; then
    if [ "$rsync_type" != "incremental" ] && [ "$rsync_type" != "mirror" ]; then
      msg='Invalid rsync_type. Please set it to either "incremental" or "mirror".'
      echo "$msg"
      unraid_notify "$msg" "failure"
      exit 1
    fi
  fi
  # If all checks passed print below
  echo "All pre-run checks passed. Continuing..."
}
#
####################
#
# This function will build a Sanoid config file for use with the script
create_sanoid_config() {
  # only make config if autosnapshots is set to "yes"
  if [ "${autosnapshots}" != "yes" ]; then
    return 0
  fi

  # create config directory if needed
  if [ ! -d "${sanoid_config_complete_path}" ]; then
    mkdir -p "${sanoid_config_complete_path}" || return 1
  fi

  # copy defaults if needed
  if [ ! -f "${sanoid_config_complete_path}sanoid.defaults.conf" ]; then
    cp /etc/sanoid/sanoid.defaults.conf "${sanoid_config_complete_path}sanoid.defaults.conf" || return 1
  fi

  local config_file="${sanoid_config_complete_path}sanoid.conf"
  local tmp_config
  tmp_config=$(mktemp "${sanoid_config_complete_path}sanoid.conf.tmp.XXXXXX") || return 1

  # build desired config from current script variables
  cat > "${tmp_config}" <<EOF
[${source_path}]
use_template = production
recursive = yes

[template_production]
hourly = ${snapshot_hours}
daily = ${snapshot_days}
weekly = ${snapshot_weeks}
monthly = ${snapshot_months}
yearly = ${snapshot_years}
autosnap = yes
autoprune = yes
EOF

  # if config already matches, do nothing
  if [ -f "${config_file}" ] && cmp -s "${tmp_config}" "${config_file}"; then
    rm -f "${tmp_config}"
    echo "Sanoid config unchanged: ${config_file}"
    return 0
  fi

  # backup old config before replacing it
  if [ -f "${config_file}" ]; then
    cp "${config_file}" "${config_file}.bak.$(date +%Y%m%d_%H%M%S)" || {
      rm -f "${tmp_config}"
      return 1
    }
  fi

  # replace config with updated retention policy
  mv "${tmp_config}" "${config_file}" || return 1
  echo "Sanoid config updated: ${config_file}"
}
#
####################
#
# This function will build a Sanoid config file for pruning the ZFS destination dataset.
# It does not create snapshots on the destination; it only prunes replicated Sanoid snapshots.
create_destination_sanoid_config() {
  # destination pruning only applies to ZFS replication
  if [ "${replication}" != "zfs" ]; then
    echo "ZFS replication not set. Skipping destination Sanoid config."
    return 0
  fi

  local tmp_config
  tmp_config=$(mktemp) || return 1

  cat > "${tmp_config}" <<EOF
[${zfs_destination_path}]
use_template = destination
recursive = yes

[template_destination]
hourly = ${destination_snapshot_hours}
daily = ${destination_snapshot_days}
weekly = ${destination_snapshot_weeks}
monthly = ${destination_snapshot_months}
yearly = ${destination_snapshot_years}
autosnap = no
autoprune = yes
EOF

  if [ "${destination_remote}" = "yes" ]; then
    local remote_config_dir="${destination_sanoid_config_complete_path}"
    local remote_config_file="${remote_config_dir}sanoid.conf"
    local remote_tmp_config="${remote_config_dir}sanoid.conf.tmp.$$"

    ssh "${remote_user}@${remote_server}" "mkdir -p \"${remote_config_dir}\"" || { rm -f "${tmp_config}"; return 1; }

    ssh "${remote_user}@${remote_server}" "if [ ! -f \"${remote_config_dir}sanoid.defaults.conf\" ]; then cp /etc/sanoid/sanoid.defaults.conf \"${remote_config_dir}sanoid.defaults.conf\"; fi" || { rm -f "${tmp_config}"; return 1; }

    scp -q "${tmp_config}" "${remote_user}@${remote_server}:${remote_tmp_config}" || { rm -f "${tmp_config}"; return 1; }

    ssh "${remote_user}@${remote_server}" "
      if [ -f \"${remote_config_file}\" ] && cmp -s \"${remote_tmp_config}\" \"${remote_config_file}\"; then
        rm -f \"${remote_tmp_config}\"
        echo \"Destination Sanoid config unchanged: ${remote_config_file}\"
      else
        if [ -f \"${remote_config_file}\" ]; then
          cp \"${remote_config_file}\" \"${remote_config_file}.bak.\$(date +%Y%m%d_%H%M%S)\" || exit 1
        fi
        mv \"${remote_tmp_config}\" \"${remote_config_file}\" || exit 1
        echo \"Destination Sanoid config updated: ${remote_config_file}\"
      fi
    " || { rm -f "${tmp_config}"; return 1; }

    rm -f "${tmp_config}"
    return 0
  fi

  # local destination config
  mkdir -p "${destination_sanoid_config_complete_path}" || { rm -f "${tmp_config}"; return 1; }

  if [ ! -f "${destination_sanoid_config_complete_path}sanoid.defaults.conf" ]; then
    cp /etc/sanoid/sanoid.defaults.conf "${destination_sanoid_config_complete_path}sanoid.defaults.conf" || { rm -f "${tmp_config}"; return 1; }
  fi

  local config_file="${destination_sanoid_config_complete_path}sanoid.conf"
  local tmp_config_dest
  tmp_config_dest=$(mktemp "${destination_sanoid_config_complete_path}sanoid.conf.tmp.XXXXXX") || { rm -f "${tmp_config}"; return 1; }
  mv "${tmp_config}" "${tmp_config_dest}" || { rm -f "${tmp_config}" "${tmp_config_dest}"; return 1; }

  if [ -f "${config_file}" ] && cmp -s "${tmp_config_dest}" "${config_file}"; then
    rm -f "${tmp_config_dest}"
    echo "Destination Sanoid config unchanged: ${config_file}"
    return 0
  fi

  if [ -f "${config_file}" ]; then
    cp "${config_file}" "${config_file}.bak.$(date +%Y%m%d_%H%M%S)" || {
      rm -f "${tmp_config_dest}"
      return 1
    }
  fi

  mv "${tmp_config_dest}" "${config_file}" || return 1
  echo "Destination Sanoid config updated: ${config_file}"
}
#
####################
#
# This fuction will autosnapshot the source dataset using Sanoid
autosnap() {
  # check if autosnapshots is set to "yes" before creating snapshots
  if [[ "${autosnapshots}" == "yes" ]]; then
    # Create the snapshots on the source directory using Sanoid if required
    echo "creating the automatic snapshots using sanoid based off retention policy"
    /usr/local/sbin/sanoid --configdir="${sanoid_config_complete_path}" --take-snapshots

    #
    # check the exit status of the sanoid command 
    if [ $? -eq 0 ]; then
      tune="2"
      unraid_notify "Automatic snapshot creation using Sanoid was successful for source: ${source_path}" "success"
    else
      unraid_notify "Automatic snapshot creation using Sanoid failed for source: ${source_path}" "failure"
    fi
  #
  else
    echo "Autosnapshots are not set to 'yes', skipping..."
  fi
}
#
####################
#
# This fuction will autoprune the source dataset using sanoid
autoprune() {
  if [[ "${autosnapshots}" == "yes" ]]; then
    echo "pruning the automatic snapshots using sanoid based off retention policy"

    if /usr/local/sbin/sanoid \
      --configdir="${sanoid_config_complete_path}" \
      --prune-snapshots \
      --force-update \
      --verbose; then
        unraid_notify "Automatic snapshot pruning using Sanoid was successful for source: ${source_path}" "success"
    else
        unraid_notify "Automatic snapshot pruning using Sanoid failed for source: ${source_path}" "failure"
        return 1
    fi
  else
    echo "Autosnapshots are not set to 'yes', skipping prune..."
  fi
}
#
####################
#
# This function will autoprune the destination ZFS dataset using Sanoid.
autoprune_destination() {
  if [ "${replication}" != "zfs" ]; then
    echo "ZFS replication not set. Skipping destination prune."
    return 0
  fi

  echo "pruning the replicated snapshots on the ZFS destination using sanoid based off destination retention policy"

  if [ "${destination_remote}" = "yes" ]; then
    if ! ssh "${remote_user}@${remote_server}" "zfs list -H \"${zfs_destination_path}\" >/dev/null 2>&1"; then
      unraid_notify "Destination dataset does not exist on remote server: ${zfs_destination_path}" "failure"
      return 1
    fi

    if ssh "${remote_user}@${remote_server}" "/usr/local/sbin/sanoid --configdir=\"${destination_sanoid_config_complete_path}\" --prune-snapshots --force-update --verbose"; then
      unraid_notify "Destination snapshot pruning using Sanoid was successful for remote destination: ${zfs_destination_path}" "success"
    else
      unraid_notify "Destination snapshot pruning using Sanoid failed for remote destination: ${zfs_destination_path}" "failure"
      return 1
    fi
    return 0
  fi

  if ! zfs list -H "${zfs_destination_path}" >/dev/null 2>&1; then
    unraid_notify "Destination dataset does not exist locally: ${zfs_destination_path}" "failure"
    return 1
  fi

  if /usr/local/sbin/sanoid \
    --configdir="${destination_sanoid_config_complete_path}" \
    --prune-snapshots \
    --force-update \
    --verbose; then
      unraid_notify "Destination snapshot pruning using Sanoid was successful for local destination: ${zfs_destination_path}" "success"
  else
      unraid_notify "Destination snapshot pruning using Sanoid failed for local destination: ${zfs_destination_path}" "failure"
      return 1
  fi
}
#
####################
#
# This function  does the zfs replication
zfs_replication() {
  # Check if replication method is set to ZFS
  if [ "$replication" = "zfs" ]; then
    # Check if the destination location was set to remote
    if [ "$destination_remote" = "yes" ]; then
      destination="${remote_user}@${remote_server}:${zfs_destination_path}"
      # check if the parent destination ZFS dataset exists on the remote server. If not, create it.
      ssh "${remote_user}@${remote_server}" "if ! zfs list -o name -H '${destination_pool}/${parent_destination_dataset}' &>/dev/null; then zfs create '${destination_pool}/${parent_destination_dataset}'; fi"
      if [ $? -ne 0 ]; then
        unraid_notify "Failed to check or create ZFS dataset on remote server: ${destination}" "failure"
        return 1
      fi
    else
      destination="${zfs_destination_path}"
      # check if the parent destination ZFS dataset exists locally. If not, create it.
      if ! zfs list -o name -H "${destination_pool}/${parent_destination_dataset}" &>/dev/null; then
        zfs create "${destination_pool}/${parent_destination_dataset}"
        if [ $? -ne 0 ]; then
          unraid_notify "Failed to check or create local ZFS dataset: ${destination_pool}/${parent_destination_dataset}" "failure"
          return 1
        fi
      fi
    fi
    # calc which syncoid flags to use, based on syncoid_mode
    local -a syncoid_flags=("-r")
    case "${syncoid_mode}" in
      "strict-mirror")
        syncoid_flags+=("--force-delete")
        ;;
      "basic")
        # No additional flags other than -r
        ;;
      *)
        echo "Invalid syncoid_mode. Please set it to 'strict-mirror', or 'basic'."
        exit 1
        ;;
    esac
    #
    # Use syncoid to replicate snapshot to the destination dataset
    echo "Starting ZFS replication using syncoid with mode: ${syncoid_mode}"
    /usr/local/sbin/syncoid $syncoid_send_options $syncoid_receive_options "${syncoid_flags[@]}" "${source_path}" "${destination}"

    if [ $? -eq 0 ]; then
      if [ "$destination_remote" = "yes" ]; then
        unraid_notify "ZFS replication was successful from source: ${source_path} to remote destination: ${destination}" "success"
      else
        unraid_notify "ZFS replication was successful from source: ${source_path} to local destination: ${destination}" "success"
      fi
    else
      unraid_notify "ZFS replication failed from source: ${source_path} to ${destination}" "failure"
      return 1
    fi
  else
    echo "ZFS replication not set. Skipping ZFS replication."
  fi
}
#
####################
#
# These below functions do the rsync replication
#
# Gets the most recent backup to compare against (used by below funcrions)
get_previous_backup() {
    if [ "$rsync_type" = "incremental" ]; then
        if [ "$destination_remote" = "yes" ]; then
            echo "Running: ssh ${remote_user}@${remote_server} \"ls ${destination_rsync_location} | sort -r | head -n 2 | tail -n 1\""
            previous_backup=$(ssh "${remote_user}@${remote_server}" "ls \"${destination_rsync_location}\" | sort -r | head -n 2 | tail -n 1")
        else
            previous_backup=$(ls "${destination_rsync_location}" | sort -r | head -n 2 | tail -n 1)
        fi
    fi
}
#
rsync_replication() {
    local previous_backup  # declare variable 

    IFS=$'\n'
    if [ "$replication" = "rsync" ]; then
        local snapshot_name="rsync_snapshot"
        if [ "$rsync_type" = "incremental" ]; then
            backup_date=$(date +%Y-%m-%d_%H:%M)
            destination="${destination_rsync_location}/${backup_date}"
        else
            destination="${destination_rsync_location}"
        fi
        #
        do_rsync() {
            local snapshot_mount_point="$1"
            local rsync_destination="$2"
            local relative_dataset_path="$3"
            get_previous_backup
            # A child dataset is only an empty folder in its parent's snapshot. Leave the children out of
            # the parent's copy, or --delete empties their backups before each child is copied itself.
            # A link at a child's path is neither copied nor kept: the child would be copied through it.
            local dataset="${source_path}${relative_dataset_path}"
            local datasets child
            local -a excludes=()
            if ! datasets=$(zfs list -r -H -o name "${dataset}"); then
                unraid_notify "Failed to list the child datasets of ${dataset}. Nothing was copied for it." "failure"
                return 1
            fi
            for child in ${datasets}; do
                [ "${child}" = "${dataset}" ] || excludes+=("--filter=hide /${child#"${dataset}"/}" "--filter=protect /${child#"${dataset}"/}/")
            done
            local link_dest_path="${destination_rsync_location}/${previous_backup}${relative_dataset_path}"
            [ -z "$previous_backup" ] && local link_dest="" || local link_dest="--link-dest=${link_dest_path}"
            echo "Link dest value is: $link_dest"
            # Log the link_dest value for debugging
            echo "Link dest value is: $link_dest"
            #
            if [ "$destination_remote" = "yes" ]; then
                # Create the remote directory 
                [ "$rsync_type" = "incremental" ] && ssh "${remote_user}@${remote_server}" "mkdir -p \"${rsync_destination}\""
                # Rsync the snapshot to the remote destination with link-dest
                #rsync -azvvv --delete $link_dest -e ssh "${snapshot_mount_point}/" "${remote_user}@${remote_server}:${rsync_destination}/"
                echo "Executing remote rsync: rsync -azvh --delete ${excludes[*]} $link_dest -e ssh \"${snapshot_mount_point}/\" \"${remote_user}@${remote_server}:${rsync_destination}/\""
rsync -azvh --delete "${excludes[@]}" ${link_dest:+"$link_dest"} -e ssh "${snapshot_mount_point}/" "${remote_user}@${remote_server}:${rsync_destination}/"

                if [ $? -ne 0 ]; then
                    unraid_notify "Rsync replication failed from source: ${source_path} to remote destination: ${remote_user}@${remote_server}:${rsync_destination}" "failure"
                    return 1
                fi
            else
                # Ensure the backup directory exists
                [ "$rsync_type" = "incremental" ] && mkdir -p "${rsync_destination}"
                # Rsync the snapshot to the local destination with link-dest
              #  rsync -avv --delete $link_dest "${snapshot_mount_point}/" "${rsync_destination}/"
              echo "Executing local rsync: rsync -avh --delete ${excludes[*]} $link_dest \"${snapshot_mount_point}/\" \"${rsync_destination}/\""
rsync -avh --delete "${excludes[@]}" ${link_dest:+"$link_dest"} "${snapshot_mount_point}/" "${rsync_destination}/"

                if [ $? -ne 0 ]; then
                    unraid_notify "Rsync replication failed from source: ${source_path} to local destination: ${rsync_destination}" "failure"
                    return 1
                fi
            fi
        }
        #
        echo "making a temporary zfs snapshot for rsync"
        # An interrupted run leaves its temporary snapshot behind, and the name is always the same.
        zfs destroy "${source_path}@${snapshot_name}" 2>/dev/null
        zfs snapshot "${source_path}@${snapshot_name}"
        if [ $? -ne 0 ]; then
            unraid_notify "Failed to create ZFS snapshot for rsync: ${source_path}@${snapshot_name}" "failure"
            return 1
        fi
        #
        local snapshot_mount_point="/mnt/${source_path}/.zfs/snapshot/${snapshot_name}"
        local failed="no"
        do_rsync "${snapshot_mount_point}" "${destination}" "" || failed="yes"
        #
        echo "deleting temporary snapshot"
        zfs destroy "${source_path}@${snapshot_name}"
        if [ $? -ne 0 ]; then
            unraid_notify "Failed to delete ZFS snapshot after rsync: ${source_path}@${snapshot_name}" "failure"
            return 1
        fi
        #
        # Replication for child sub-datasets
        local child_datasets
        if ! child_datasets=$(zfs list -r -H -o name "${source_path}"); then
            unraid_notify "Failed to list the child datasets of ${source_path}. They were not copied." "failure"
            return 1
        fi
        #
        # Copying the parent also clears an old link or file where a child's folder goes. When a dataset
        # was not copied, leave out everything below it, or a child could be copied through such a link.
        local not_copied=""   # one dataset per line
        [ "$failed" = "yes" ] && not_copied="${source_path}"
        for child_dataset in ${child_datasets}; do
            [ "${child_dataset}" = "${source_path}" ] && continue
            if grep -qxF -- "${child_dataset%/*}" <<< "${not_copied}"; then
                unraid_notify "Skipped ${child_dataset}, because the dataset above it was not copied." "failure"
                not_copied+=$'\n'"${child_dataset}"
                continue
            fi
            local relative_path=$(echo "${child_dataset}" | sed "s|^${source_path}/||g")
            echo "making a temporary zfs snapshot (child) for rsync"
            zfs destroy "${child_dataset}@${snapshot_name}" 2>/dev/null
            if ! zfs snapshot "${child_dataset}@${snapshot_name}"; then
                unraid_notify "Failed to create ZFS snapshot for rsync: ${child_dataset}@${snapshot_name}" "failure"
                failed="yes"
                not_copied+=$'\n'"${child_dataset}"
                continue
            fi
            snapshot_mount_point="/mnt/${child_dataset}/.zfs/snapshot/${snapshot_name}"
            child_destination="${destination}/${relative_path}"
            if ! do_rsync "${snapshot_mount_point}" "${child_destination}" "/${relative_path}"; then
                failed="yes"
                not_copied+=$'\n'"${child_dataset}"
            fi
            if ! zfs destroy "${child_dataset}@${snapshot_name}"; then
                unraid_notify "Failed to delete ZFS snapshot after rsync: ${child_dataset}@${snapshot_name}" "failure"
                failed="yes"
            fi
        done
        #
        # Each failure above has already sent its own notification.
        if [ "$failed" = "yes" ]; then
            echo "Rsync replication did not copy everything. See the errors above."
            return 1
        fi
        #
        # Send a single success Unraid notification after all datasets (main and child) have been processed.
        if [ "$destination_remote" = "yes" ]; then
            unraid_notify "Rsync ${rsync_type} replication was successful from source: ${source_path} to remote destination: ${remote_user}@${remote_server}:${destination}" "success"
        else
            unraid_notify "Rsync ${rsync_type} replication was successful from source: ${source_path} to local destination: ${destination}" "success"
        fi
    fi
}

#
########################################
#
# run the above functions 
pre_run_checks || exit 1
create_sanoid_config || exit 1
create_destination_sanoid_config || exit 1
autosnap || exit 1
rsync_replication || exit 1
zfs_replication || exit 1
autoprune_destination || exit 1
autoprune || exit 1