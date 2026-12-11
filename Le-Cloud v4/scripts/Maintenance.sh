#!/bin/bash
#!/bin/bash
#Code by Jens Hunfeld - Lehrling
#Version 1.1.0
proxy_name=Proxy-0
wartung_restart=false
main_verz=`pwd`
config_file=../config.yml
maintenance=$(awk '/^Maintenance:/ {found=1} found && /Activate:/ {sub(/.*Activate: */, ""); print; exit}' "$config_file")
maintenance_countdown=$(awk '/^Maintenance:/ {found=1} found && /countdown:/ {sub(/.*countdown: */, ""); print; exit}' "$config_file")
maintenance_broadcast_command=$(awk '/^Maintenance:/ {found=1} found && /broadcast-command:/ {sub(/.*broadcast-command: */, ""); print; exit}' "$config_file")
maintenance_screen=$(awk '/^Maintenance:/ {found=1} found && /screen:/ {sub(/.*screen: */, ""); print; exit}' "$config_file")
maintenance_prefix=$(awk '/^Maintenance:/ {found=1} found && /prefix:/ {sub(/.*prefix: */, ""); print; exit}' "$config_file")

if [[ "$maintenance" == "false" ]]; then
    screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cWartungsarbeiten in &760 &cSekunden!^M"
      sleep 29
        screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cWartungsarbeiten in &730 &cSekunden!^M"
          sleep 19
            screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cWartungsarbeiten in &710 &cSekunden!^M"
              sleep 5
            screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cWartungsarbeiten in &75 &cSekunden!^M"
              sleep 1
            screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cWartungsarbeiten in &74 &cSekunden!^M"
              sleep 1
            screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cWartungsarbeiten in &73 &cSekunden!^M"
              sleep 1
            screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cWartungsarbeiten in &72 &cSekunden!^M"
              sleep 1
            screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cWartungsarbeiten in &71 &cSekunden!^M"
              sleep 1
              screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cWartungsarbeiten wurden aktiviert!^M"
                screen -S $proxy_name -p 0 -X stuff "maintenance Präventive-Maßnahmen^M"
                screen -S $proxy_name -p 0 -X stuff "maintenance motd^M"
                        if [[ "$wartung_restart" == "true" ]]; then

                          screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command  &4$maintenance_prefix &7» &cRestart in &75 &cSekunden!^M"
                            sleep 1
                          screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cRestart in &74 &cSekunden!^M"
                            sleep 1
                          screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cRestart in &73 &cSekunden!^M"
                            sleep 1
                          screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cRestart in &72 &cSekunden!^M"
                            sleep 1
                          screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cRestart in &71 &cSekunden!^M"
                            sleep 1
                            screen -S $maintenance_screen -p 0 -X stuff "$maintenance_broadcast_command &4$maintenance_prefix &7» &cServer Restart^M"

                          screen -S $maintenance_screen -p 0 -X stuff "end^M"
                        fi
  fi



