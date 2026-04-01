#!/bin/bash

File=history.txt

Query(){
        echo "=============================="
        read -p "Enter USERNAME : " user

        if ! grep -q "$user" "$File"; then
                echo "Invalid Username"
		exit 1
        fi

        echo "---- Records for $user ----"
        while read -r line; do
                score=$(echo "$line" | cut -d "|" -f 2 | cut -d " " -f 2)
                cause=$(echo "$line" | cut -d "|" -f 3 | cut -d " " -f 2)
                duration=$(echo "$line" | cut -d "|" -f 4 | cut -d " " -f 2)
                time=$(echo "$line" | cut -d "]" -f1)
                echo "$time] score : $score | cause : $cause | duration : $duration"
        done < $File
        echo "---------------------------"
}


if [[ ! -s "$File" ]];then
	echo "History.txt is missing or empty"
	exit 1
fi

echo "=============================="
echo "   SNAKE GAME - MENU"
echo "=============================="
echo "1. Query by user name"
echo "2. View recent games "
echo "3. View analytics"
echo "4. Delete entries"
echo "5. Log rotation"
echo "6. view by sorting"
echo "7. Exit"
echo "=============================="

read -p "What's on your mind today? : " choose

case $choose in
	1) Query ;;
	2) Recent ;;
	3) analytics ;;
	4) delete ;;
	5) Rotation ;;
	6) Sort ;;
	7) Exit ;;
	*) echo "Invalid option!";;
esac

