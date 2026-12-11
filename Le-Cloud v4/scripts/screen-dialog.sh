VER='2.1.4'
while true; do 
    let i=0; W=()
 
while read -r line; do     
    let i=$i+1
        W+=($i "$line") 
            done < <(ls /var/run/screen/S-example/ | grep .) 
        FILE=$(dialog --title "Le-Manager- Minecraft Screen-Sessions" --cancel-label "Refresh" --menu "STRG+A+D = exit screen" 15 50 0 "${W[@]}" 3>&2 2>&1 1>&3)
            RESULT=$? 
                clear 
    if [ $RESULT -eq 0 ]
        then screen -x "${W[$((FILE * 2 -1))]}" 
    fi 
done





