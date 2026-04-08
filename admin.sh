#!/bin/bash

File=history.txt


available(){
	cut -d ']' -f2 "$File" | cut -d ' ' -f2 | sort | uniq | while read -r line; do
		echo "-> $line"
	done
}


analyseByname(){
	local user
	echo "=============================="
	echo "AVAILABLE USERNAMES : "
	available
	echo "=============================="
	read -p "Enter USERNAME : " user
	grep -E "] $user |" "$File" | awk '
	{
		sum+=$5+0;
		count+=1;
	}
	END{
		MEANSCORE=sum/count;
		print 
	}
	'
}



Query(){
		local user
		echo "=============================="
		echo "AVAILABLE USERNAMES : "
		available
		echo "=============================="
        read -p "Enter USERNAME : "  user

        if ! grep -qE "] $user \|" "$File"; then
                echo "Invalid Username"
				exit 1
        fi

        echo "---- Records for $user ----"
        grep -E "] $user |" "$File" | while read -r line; do
                score=$(echo "$line" | cut -d "|" -f 2 | cut -d " " -f 2)
                cause=$(echo "$line" | cut -d "|" -f 3 | cut -d " " -f 2)
                duration=$(echo "$line" | cut -d "|" -f 4 | cut -d " " -f 2)
                time=$(echo "$line" | cut -d "]" -f1)
                echo "$time] score : $score | cause : $cause | duration : $duration"
        done 
        echo "---------------------------"
}

Recent(){
	local num
	echo "=============================="
	read -p "Number of lines games you wanna view : " num
	head -n $num "$File" | less
	echo "Thank you for visiting"
	echo "=============================="	
}

analytics(){
	local num
	echo "=============================="
	echo "NAME : 1"
	echo "TIMESTAMP : 2"
	echo "ENTIRE FILE : 3"
	echo "=============================="
	echo "Enter number"
	echo "According to which you want your analytics to be sorted by"
	read -p "ENTER NUMBER : " num
	# case $analynum in
	# 	1)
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
