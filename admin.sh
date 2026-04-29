#!/bin/bash

RED='\e[31m'
GREEN='\e[32m'
YELLOW='\e[33m'
BLUE='\e[34m'
CYAN='\e[36m'
BOLD='\e[1m'
RESET='\e[0m'
MAGENTA='\e[35m'
File=history.txt
MaximumSCORE=1000

readcolour(){
	echo -ne "\e[1;38;2;0;0;0;48;2;255;255;180m"
}
resetcolour(){
	echo -ne "$RESET"
}

gobacklevel(){
	[[ "$1" == "q" ]] && clear && draw && echo -e "${CYAN}Returing${RESET}" && sleep 0.5 && "$2"
}

#function i used to tell users to press enter to go back
goback(){
	echo -e "$YELLOW"
	echo -e "Press only the ${BOLD}'q'${RESET}${YELLOW} key to return to the main menu"
	echo -e "$RESET"
}
#clear when they go back
cleargoback(){
	[[ "$1" == "q" ]] && clear && draw && echo -e "${CYAN}Returning to main menu${RESET}" && sleep 1 && main
}

draw(){
	echo -e "\033[32m"
	cat << EOF
	┌───────────────────────────────────────────────────────────────────────────────┐
	│  ____   _   _   ___   _  __ _____      ____  _      ___  _____   ____  _   _  │
	│ / ___| | \ | | / _ \ |_|/ /| ____|    / ___|| |    |_ _||_   _| / ___||_| |_| │
	│ \___ \ |  \| |/ /_\ \| ' / |  _|     | |  _ | |     | |   | |  | |    |  _  | │
	│  ___) || |\  ||  _  || . \ | |___    | |_| || |___  | |   | |  | |___ | | | | │
	│ |____/ |_| \_||_| |_||_|\_\|_____|    \____||_____||___|  |_|   \____||_| |_| │
	│                                                                               │
	└───────────────────────────────────────────────────────────────────────────────┘

EOF
echo -e "$RESET"
return 0
}

#function to list available usernames
available(){ 
	cut -d '|' -f1 "$File" | cut -d ' ' -f3- | sort | uniq | while read -r line; do
		echo -e "	-> $line"
	done
}

#function to get start and end times for filtering
getUserEnteredTime(){
	local start_time end_time
	
		echo -e "${GREEN}Enter starting and end time for $1${RESET}"
		goback
		read -p "Start time (HH:MM:SS) : " start_time
		cleargoback "$start_time"
		if [[ ! "$start_time" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$ ]];then
			clear 
			draw
			echo -e "${RED}Invalid format${RESET}"
			sleep 1
			clear && draw
			getUserEnteredTime "$1"
			return
		fi
		read -p "End time (HH:MM:SS)   : " end_time
		cleargoback "$end_time" 
		if [[ ! "$end_time" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$ ]];then
			clear 
			draw
			echo -e "${RED}Invalid format${RESET}"
			sleep 1
			clear && draw
			getUserEnteredTime "$1"
			return
		fi

		# Return as globals for later use

		FILTER_DATE="${arr[date]}"
		FILTER_START="$start_time"
		FILTER_END="$end_time"
		FILTER_MODE="range"
}

#used to filter by time(used in analytics)
availableTime(){
	local time line date ans start_time end_time i
	time=$(cut -d '[' -f2 "$File" | cut -d ' ' -f1 | sort -rt '-' -k1,1 -k2,2 -k3,3 | uniq)		#extracting available dates with latest dates first
	echo -e "${YELLOW}	AVAILABLE DATES : ${RESET}"
	echo
	declare -a arr	#declaring array to store the date with indexes
	i=0
	for line in $time;do
		arr+=($line) #appending dates to the array
		((i++))
		echo "	${i}-> $line"
	done
	echo
	goback
	echo -e "$CYAN"
	readcolour
	read -p "Select date (Enter number which is the index of the day you wanna choose) : " date
	resetcolour
	echo -e "$RESET"
	cleargoback "$date"
	if [[ "$date" =~ [^0-9]+$ || -z "${arr[date-1]}" ]]; then  #checks if the number inputed fits the format
		clear 
		draw
        echo -e "${RED}Invalid input.${RESET}"	#returns to the main menu if incorrect
		sleep 1
		return 1
    fi
	((date--))
	clear
	draw
	#printing again

	echo -e "${YELLOW}	AVAILABLE DATES : ${RESET}"
	echo
	i=0
	for line in $time;do
		((i++))
		echo "	${i}-> $line"
	done

	echo -e "${CYAN}"
	goback
	echo -e "$CYAN"
	readcolour
	read -p "Do you want to filter by time range for "${arr[date]}"? (y/n) : " ans
	resetcolour
	echo -e "$RESET"
	cleargoback "$ans"
	echo -e "$RESET"
	if [[ $ans =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then  #the condition returns true for a variety of cases for yes not just y
		clear
		draw
		getUserEnteredTime "${arr[date]}"
	
	elif [[ $ans =~ ^[nN](o|O)?[[:space:]]*$ ]];then
		FILTER_DATE="${arr[date]}"
		FILTER_START=""
		FILTER_END=""
		FILTER_MODE="date"
	else 
		clear
		draw
		echo -e "${RED}Invalid input!${RESET}"
		sleep 1
		main
	fi
	clear && draw
}

#function to check if the time in the data is in range of what the user has entered(filtering by timestamp)
timeInRange() {
    local t="$1" s="$2" e="$3"
    [[ "$t" < "$s" ]] && return 1   # t is before start
    [[ "$t" > "$e" ]] && return 1   # t is after end
    return 0
}

#analysis by filtering by username and optional time filtering 
analyseByname(){
	local user ans ts rec_date rec_time key
	echo -e "${YELLOW}    AVAILABLE USERNAMES : ${RESET}"
	available
	goback
	readcolour
	read -p "Enter USERNAME : " user
	resetcolour
	cleargoback "$user"
	if ! grep -qE "] $user \|" "$File"; then    #if the entered username is not in the file returning
		clear
		draw
        echo -e "${RED}Invalid username.${RESET}"
		sleep 1
        clear 
		draw
		unset "$user"
		analyseByname
    fi
	clear && draw
	echo -e "${YELLOW}    AVAILABLE USERNAMES : ${RESET}"
	available
	goback
	echo -e "$CYAN"
	readcolour
	read -p "Do you want to filter by time for $user?(y/n) : " ans
	resetcolour
	echo -e "$RESET"
	cleargoback "$ans"
	clear 
	draw
	if [[ $ans =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
		# Reset global variables before calling
		FILTER_DATE="" FILTER_START="" FILTER_END="" FILTER_MODE=""
		clear 
		draw
		availableTime || return 1

	elif [[ $ans =~ ^[nN](o|O)?[[:space:]]*$ ]];then
		FILTER_MODE="none"
	else 
		clear
		draw
		echo -e "${RED}Invalid input!${RESET}"
		sleep 1
		main
	fi

	grep -E "] $user \|" "$File" | while read -r line; do
		
		ts=$(echo $line | grep -oE "\[[^]]*\]" | sed 's/[][]//g')       #extract date and time in [date and time] format
 		rec_date=$(echo "$ts" | cut -d ' ' -f1)							#recorded date
		rec_time=$(echo "$ts" | cut -d ' ' -f2)							#recorded time

		case "$FILTER_MODE" in			#the following case filters the lines based on the filter selected 
			date)
				[[ "$rec_date" != "$FILTER_DATE" ]] && continue ;;
			range)
				[[ "$rec_date" != "$FILTER_DATE" ]] && continue 
				timeInRange "$rec_time" "$FILTER_START" "$FILTER_END" || continue ;;
		esac

		echo "$line"
	done | awk -F'[|]' -v user="$user" -v INT_MAX="$MaximumSCORE" ' #INT_MAX is passed for min score calculation
	function max(a,b){
		if(a>b) return a;
		else return b;
	}
	function min(a,b){
		if(a>b) return b;
		else return a;
	}
	BEGIN{
		printf "%s   ---analytics for %s---%s\n","\033[33m",user,"\033[0m"     #for yellow and reset
		printf "\n"
		MIN=INT_MAX
	}
	{
		score=$2+0 #to get score as an integer
		MAX = max(MAX,score)  #to get the max score
		MIN = min(MIN,score)  #to get the min total score
		sumSCORE += score;
		sumTIME += $4+0; #to get duration as an integer
		cause=$3;
		MODE = $5
		gsub(/^[ \t]+|[ \t]+$/,"",MODE);
		gsub(/^[ \t]+|[ \t]+$/,"",cause); 	#triming cause whitespaces
		count +=1;
		if( cause ~ /WALL/ ) countWALL += 1;
		if ( cause ~ /MESS_FOOD/ ) countMESS += 1;
		if ( MODE ~ /classic/ ) countCLASS +=1;
	}
	END {
		if(count == 0){
			printf "%s%s%s\n", "\033[31m", "No valid records found for the selected filter.", "\033[0m"
			printf "\n"
			exit 1
		} #adding a 28left padding for looks
		printf "%-28s %s\n","User:",user
		printf "%-28s %d\n","Total games:",count
		printf "%-28s %d\n","Max score:",MAX
		printf "%-28s %d\n","Min score:",MIN
		printf "%-28s %.2f\n","Mean score:",sumSCORE/count
		printf "%-28s %.2f\n","Avg duration survived:",sumTIME/count
		printf "%-28s %.2f\n","Wall death %:", (countWALL/count)*100
		printf "%-28s %.2f\n","Self death %:", ((count-countWALL-countMESS)/count)*100
		printf "%-28s %.2f\n","Mess food death %:",(countMESS/count)*100
		printf "%-28s %.2f\n","Classic mode played %:",(countCLASS/count)*100
		printf "%-28s %.2f\n","Beast mode played %:",((count-countCLASS)/count)*100
		print ""
		printf "%s   -------------------------%s\n","\033[033m","\033[0m"
	}
	'
	# [[ "$?" == '1' ]] && clear && draw && echo -e "${CYAN}Returning to the main menu${RESET}" && sleep 1 && return
	echo 
	echo -ne "${CYAN}Press only the ENTER key to go back to the main menu${RESET}"
	while :;do
		read -rsn1 key
		[[ "$key" == "" ]] && clear && draw && echo -e "${CYAN}Returning${RESET}" && sleep 1 && main;
	done
}

#filtering by time stamp
analyseByTimestamp() {
	local key
	FILTER_DATE="" FILTER_START="" FILTER_END="" FILTER_MODE=""
	availableTime || return 1
	clear && draw
	grep "\[$FILTER_DATE " "$File" | awk -F'[|]' -v mode="$FILTER_MODE" -v st="$FILTER_START" -v et="$FILTER_END" -v INT_MAX="$MaximumSCORE" '
	function timeInRange(t){return (t >= st && t <= et)}
	function max(a,b){
		if(a>b) return a;
		else return b;
	}
	function min(a,b){
		if(a>b) return b;
		else return a;
	}
	BEGIN{
		print ""
	}
	{
	split($1,a," "); 		#spliting the first field to get date and time
	sub(/\[/,"",a[1]) 		#removing [ to get date
	sub(/\]/,"",a[2]) 		#removing ] to get time
	rec_time=a[2] 			#recorded time
	user=a[3] 
	score=$2+0  
	cause=$3
	duration=$4+0
	MODE=$5					
	gsub(/^[ \t]+|[ \t]+$/,"",MODE)     #trimming MODE 
	gsub(/^[ \t]+|[ \t]+$/,"",cause) 	#trimming cause
	if (mode == "range" && !timeInRange(rec_time)){next;}

	# calculating global score

	if(count==0) MIN=INT_MAX;			#initializing MIN
	sumSCORE += score; 					
	sumDURATION += duration 
	count += 1
	if( cause ~ /WALL/ ) countWALL+=1;	#calculating fraction wall death
	if ( cause ~ /MESS_FOOD/ ) countMESS+=1;
	if ( MODE ~ /classic/ ) countCLASS+=1;
	MAX = max(MAX,score);
	MIN = min(MIN,score);

	#calculating user data

	if( countUSER[user]==0 ) minUSER[user]=INT_MAX;
	scoreUSER[user] += score; 			
	USER[user]=user
	countUSER[user]+=1;
	durationUSER[user] += duration;
	wall[user] += (cause ~ /WALL/) ? 1 : 0;
	mess[user] += (cause ~ /MESS_FOOD/ ) ? 1 : 0;
	class[user] += (MODE ~ /classic/ ) ? 1 : 0;
	maxUSER[user]=max(maxUSER[user],score);
	minUSER[user]=min(minUSER[user],score);
  	}
	END{
		printf "-------%s%s%s-------\n","\033[33m","Global analytics","\033[0m"
		print ""
		if(count == 0) {printf "%s%s%s\n","\033[31m","No record for the given filter","\033[0m";exit;}
		printf "%-28s %d\n","Total games:",count;
		printf "%-28s %d\n","Max score:", MAX;
		printf "%-28s %d\n","Min score:", MIN;
		printf "%-28s %.2f\n","Mean score:", sumSCORE/count;
		printf "%-28s %.2f\n","Avg duration survived:", sumDURATION/count;
		printf "%-28s %.2f\n","Wall death %:", (countWALL/count)*100;
		printf "%-28s %.2f\n","Self death %:" ,((count-countWALL-countMESS)/count)*100;
		printf "%-28s %.2f\n","MESS_FOOD death%:",(countMESS/count)*100;
		printf "%-28s %.2f\n","Classic mode%:",(countCLASS/count)*100;
		printf "%-28s %.2f\n","Beast mode%:",((count-countCLASS)/count)*100;
		print ""
		print "------------------------------"
		
		print ""
		print "\033[1;36mUSER PERFORMANCE\033[0m"
		print "--------------------------------------------------------------------------"
		printf "%-12s %-6s %-10s %-10s %-10s %-12s\n","User","Count","Max","Min","Mean","Avg Time"
		print "--------------------------------------------------------------------------"

		for (u in USER){
			printf "%-12s %-6d %-10.2f %-10.2f %-10.2f %-12.2f\n",
			u,
			countUSER[u],
			maxUSER[u],
			minUSER[u],
			scoreUSER[u]/countUSER[u],
			durationUSER[u]/countUSER[u]
		}
		print ""

		print "\033[1;35mGAME STATS\033[0m"
		print "--------------------------------------------------------------------------------"
		printf "%-12s %-10s %-10s %-15s %-12s %-12s\n","User","Wall%","Self%","MESS_FOOD%","Classic%","Beast%"
		print "--------------------------------------------------------------------------------"

		for (u in USER){
			printf "%-12s %-10s %-10s %-15s %-12s %-12s\n",
			u,
			((wall[u]/countUSER[u])*100)"%",
			(((countUSER[u]-wall[u]-mess[u])/countUSER[u])*100)"%",
			((mess[u]/countUSER[u])*100)"%",
			((class[u]/countUSER[u])*100)"%",
			(((countUSER[u]-class[u])/countUSER[u])*100)"%"
		}


		print "--------------------------------------------------------------------------------";
	}

	'
	echo
	echo -e "${CYAN}Press ENTER to continue${RESET}"
	while :;do
		read -rsn1 key
		[[ "$key" == "" ]] && break
		continue
	done
}

#Full file analytics
analyseENTIREfile(){
	local key
	awk -F'[|]' -v INT_MAX="$MaximumSCORE" '
	function max(a,b){
		if(a>b) return a;
		else return b;
	}
	function min(a,b){
		if(a>b) return b;
		else return a;
	}
	BEGIN{
	print ""
	}
	{
	split($1,a," ") #splitting first field
	user=a[3]
	score = $2+0;
	duration = $4+0;
	cause = $3					#cause of death is a string
	MODE = $5
	gsub(/^[ \t]+|[ \t]+$/,"",MODE) 
	gsub(/^[ \t]+|[ \t]+$/,"",cause) 	#triming cause

	#calculating global data

	if(count==0) MIN=INT_MAX
	sumSCORE += score; 					
	sumDURATION += duration;
	count += 1;
	countWALL += (cause ~ /WALL/) ? 1 : 0;
	countMESS += (cause ~ /MESS_FOOD/) ? 1 : 0;
	MAX = max(MAX,score);
	MIN = min(MIN,score);

	#calculating user data

	if( countUSER[user]==0 ) minUSER[user]=INT_MAX;
	USER[user]=user;
	countUSER[user]+=1;
	durationUSER[user]+=duration;
	scoreUSER[user]+=score;
	wall[user]+= (cause ~ /WALL/) ? 1 : 0;
	mess[user]+= (cause ~ /MESS_FOOD/) ? 1 : 0;
	class[user]+= (MODE ~ /classic/ ) ? 1 : 0;
	maxUSER[user]=max(maxUSER[user],score);
	minUSER[user]=min(minUSER[user],score);
	}
	END {
		printf "-------%s%s%s-------\n","\033[33m","Global analytics","\033[0m"
		print ""
		if(count == 0) {printf "%s%s%s\n","\033[31m","No record for the given filter","\033[0m";exit;}
		printf "%-28s %d\n","Total games:",count;
		printf "%-28s %d\n","Max score:", MAX;
		printf "%-28s %d\n","Min score:", MIN;
		printf "%-28s %.2f\n","Mean score:", sumSCORE/count;
		printf "%-28s %.2f\n","Avg duration survived:", sumDURATION/count;
		printf "%-28s %.2f\n","Wall death %:", (countWALL/count)*100;
		printf "%-28s %.2f\n","Self death %:" ,((count-countWALL-countMESS)/count)*100;
		printf "%-28s %.2f\n","MESS_FOOD death%:",(countMESS/count)*100;
		printf "%-28s %.2f\n","Classic mode%:",(countCLASS/count)*100;
		printf "%-28s %.2f\n","Beast mode%:",((count-countCLASS)/count)*100;
		print ""
		print "------------------------------"
		
		print ""
		print "\033[1;36mUSER PERFORMANCE\033[0m"
		print "--------------------------------------------------------------------------"
		printf "%-12s %-6s %-10s %-10s %-10s %-12s\n","User","Count","Max","Min","Mean","Avg Time"
		print "--------------------------------------------------------------------------"

		for (u in USER){
			printf "%-12s %-6d %-10.2f %-10.2f %-10.2f %-12.2f\n",
			u,
			countUSER[u],
			maxUSER[u],
			minUSER[u],
			scoreUSER[u]/countUSER[u],
			durationUSER[u]/countUSER[u]
		}
		print ""

		print "\033[1;35mGAME STATS\033[0m"
		print "--------------------------------------------------------------------------------"
		printf "%-12s %-10s %-10s %-15s %-12s %-12s\n","User","Wall%","Self%","MESS_FOOD%","Classic%","Beast%"
		print "--------------------------------------------------------------------------------"

		for (u in USER){
			printf "%-12s %-10s %-10s %-15s %-12s %-12s\n",
			u,
			((wall[u]/countUSER[u])*100)"%",
			(((countUSER[u]-wall[u]-mess[u])/countUSER[u])*100)"%",
			((mess[u]/countUSER[u])*100)"%",
			((class[u]/countUSER[u])*100)"%",
			(((countUSER[u]-class[u])/countUSER[u])*100)"%"
		}


		print "--------------------------------------------------------------------------------";
	}
	' "$File"
	echo
	echo -e "${CYAN}Press ENTER to continue${RESET}"
	while :;do
		read -rsn1 key
		[[ "$key" == "" ]] && break
		continue
	done
}


#to query about a given username
Query(){
		local user key
		echo 
		echo -e "${YELLOW}    AVAILABLE USERNAMES : ${RESET}"
		available
		goback
		echo
		readcolour
        read -p "Enter USERNAME : "  user
		resetcolour
		
		clear && draw
        if ! grep -qE "] $user \|" "$File"; then
				cleargoback "$user"
                echo -e "${RED}Invalid Username${RESET}"
				sleep 0.5
				return 1
        fi

        echo -e "${CYAN}---- Records for $user ----${RESET}"
		echo -e ""
       
		grep -E "] $user \|" "$File" | sort -rt ']' -k1,1 | awk -F'[|]' '									#using awk for stlyish printing
		BEGIN{
		printf "%-15s %-14s %-8s %-8s %-12s %-8s\n","DATE","TIME","SCORE","CAUSE","DURATION","MODE";			
		print "-------------------------------------------------------------------------"
		}
		{
		split($1,a," ")
		sub(/\[/,"",a[1])
		sub(/\]/,"",a[2])
		score = $2+0
		cause=$3
		duration = $4+0
		MODE = $5
		sub(/^[ \t]+|[ \t]+$/,"",MODE)	
		sub(/^[ \t]+|[ \t]+$/,"",cause)		#trimming causev
		printf "%-15s %-14s %-8d %-8s %-12d %-8s\n",a[1],a[2],score,cause,duration,MODE;
		}
		'

		echo ""
        echo -e "-------------------------------------------------------------------------"
		echo
		echo -ne "${CYAN}Press ENTER to return to the main menu${RESET}"
		while :;do
			read -rsn1 key
			[[ "$key" != "" ]] && continue;
			break
		done
}

Recent(){
	local num tmpe
	echo -e "${YELLOW}The file will be in the following format${RESET}"
	echo -e "${BOLD}"
	echo -e "[YYYY-MM-DD HH:MM:SS] username | score | cause of death | duration | Mode${RESET}"
	goback
	readcolour
	read -p "Number of lines you wanna view : " num
	resetcolour
	

	if [[ ! "$num" =~ ^[0-9]+$ ]];then		#if input is purely not a number
		cleargoback "$num"
		clear 
		draw
		echo -e "${RED}You entered an invalid number${RESET}"
		sleep 1
		return 1
	fi
	tmpe=$(mktemp)
	{
    echo -e "${YELLOW}The format of the data is as following${RESET}"
    echo -e "${BOLD}[YYYY-MM-DD HH:MM:SS] username | score | cause of death | duration | Mode${RESET}"
    echo -e "=============================="
    sort -rt ']' -k1,1 "$File" | head -n $num
	} | less -R
	clear
	draw
	echo -e "${CYAN}Returning to main menu${RESET}"
	rm -f "$tmpe"
	sleep 1
}

analytics(){
	local num key
	echo -e "---- Available options ----"
	echo -e "$CYAN"
	echo -e "NAME : 		1"
	echo -e "TIMESTAMP : 	2"
	echo -e "ENTIRE FILE : 	3"
	echo -e "$RESET"
	echo -e "---------------------------"
	goback
	readcolour
	read -p "How do you want to filter the analytics?(Enter Number) : " num
	resetcolour
	cleargoback "$num"
	case $num in
		1) clear && draw && analyseByname ;;
		2) clear && draw && analyseByTimestamp ;;
		3) clear && draw && analyseENTIREfile ;;
		*) clear && draw && echo -e "${RED}Invalid option!${RESET}" && sleep 0.5; return  1;;
	esac
}


delete(){
	local choice user deleted_count confirm ts rec_date rec_time matched_str
	tmp=$(mktemp) #making a temp. file
	echo -e "${CYAN}"
	echo -e "   DELETE ENTRIES"
	echo -e "${RESET}--------------------${CYAN}"
	echo 
	echo -e "1. Delete by username"
	echo -e "2. Delete by Timestamp"
	echo -e "3. Delete by Invalid entries"
	echo -e "$RESET"
	echo -e "--------------------"
	goback
	readcolour
	read -p "Choose option(Enter number) : " choice
	resetcolour
	cleargoback "$choice"

	case $choice in
		1)
			clear && draw
			echo -e "$YELLOW"
			echo -e "    AVAILABLE USERNAMES"
			echo -e "$RESET"
			available
			goback
			readcolour
			read -p "Enter username : " user
			resetcolour
			cleargoback "$user"
			deleted_count=$(grep -cE "\] $user \|" "$File") #getting the count of entries of choosen user

			if ! grep -qE "\] $user \|" "$File"; then
				echo -e "${RED}No entries found for $user.${RESET}"
				rm -f "$tmp"
				return 1
			fi
			echo 
			clear && draw
			echo -e "${YELLOW}The following $deleted_count entries will be deleted for $user ${RESET}"
			echo
			grep -E "\] $user \|" "$File"
			echo
			readcolour
			echo -ne "Are you sure you want to delete these ${BOLD}$deleted_count${RESET} entries(y/n) : " 
			read confirm
			resetcolour

			if [[ $confirm =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
				grep -vE "\] $user \|" "$File" > "$tmp" && mv "$tmp" "$File"  #deleting the lines
				echo -e ""
				echo -e "${GREEN}SUCCESSFULLY DELETED${RESET}" && sleep 1
				main
			elif [[ $confirm =~ ^[nN](o|O)?[[:space:]]*$ ]];then
				clear && draw
				echo -e "${CYAN}DELETION ABORTED${RESET}" && sleep 1
				main
			    rm -f "$tmp"
			else 
				clear
				draw
				echo -e "${RED}Invalid input!${RESET}"
				sleep 1
				main
			fi ;;

		2)
			clear && draw
			FILTER_DATE="" FILTER_START="" FILTER_END="" FILTER_MODE=""
			availableTime || { rm -f "$tmp"; return 1; }
			echo
			matched_str=""
			while read -r line; do
				ts=$(echo "$line" | grep -oE "\[[^]]*\]" | sed 's/[][]//g')  #getting only the times
				rec_date=$(echo "$ts" | cut -d ' ' -f1)				#recorded date
				rec_time=$(echo "$ts" | cut -d ' ' -f2)				#recorded time

				case $FILTER_MODE in 	# the case filters all the lines to be deleted in append them to matched_str
					date)
						[[ "$rec_date" != "$FILTER_DATE" ]] && continue;;
					range)
						[[ "$rec_date" != "$FILTER_DATE" ]] && continue;
						timeInRange "$rec_time" "$FILTER_START" "$FILTER_END" || continue;;
				esac

				matched_str+="$line"$'\n'
			done < <(grep -E "\[$FILTER_DATE " "$File")  

			clear && draw

			if [[ -z "$matched_str" ]];then		#if string is empty
				echo -e "${RED}No entries found for the selected filter.${RESET}"
				rm -f "$tmp"
				main
			fi

			deleted_count=$(echo "$matched_str" | grep -c .)
			echo -e "${YELLOW}The following $deleted_count lines will be deleted.${RESET}"
			echo
			echo "$matched_str"
			readcolour
			read -p "Are you sure you want to delete these $deleted_count entries(y/n) : " confirm
			resetcolour
			if [[ $confirm =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
				while read -r line; do
					ts=$(echo "$line" | grep -oE "\[[^]]*\]" | sed 's/[][]//g')  #getting only the times
					rec_date=$(echo "$ts" | cut -d ' ' -f1)				#recorded date
					rec_time=$(echo "$ts" | cut -d ' ' -f2)				#recorded time
					keep=1
					case $FILTER_MODE in
						date)
							[[ "$rec_date" == "$FILTER_DATE" ]] && keep=0;;
						range)
							if [[ "$rec_date" == "$FILTER_DATE" ]]; then
        						timeInRange "$rec_time" "$FILTER_START" "$FILTER_END" && keep=0
    						fi ;;
					esac
					[[ $keep -eq 1 ]] && echo "$line"
				done < "$File" > "$tmp"
				mv "$tmp" "$File"
				echo -e "${GREEN}SUCCESSFULLY DELETED${RESET}"
	
			elif [[ $confirm =~ ^[nN](o|O)?[[:space:]]*$ ]];then
				clear && draw
				echo -e "${CYAN}DELETION ABORTED${RESET}" 
				rm -f "$tmp"
			else 
				clear && draw
				echo -e "${RED}Invalid input!${RESET}"
				sleep 1
				main
			fi
			;;
		3)
			clear && draw
			valid_pattern='^\[[0-9]{4}-([0][1-9]|[1][0-2])-([0][1-9]|[12][0-9]|[3][01]) [01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]\] .* \| [0-9]+ \| (WALL|SELF|MESS_FOOD) \| [0-9]+ | (classic|beast)$' #all lines statisfying [YYYY:MM:DD HH:MM:SS] NAME | score | cause | duration
			deleted_pattern=$(grep -cvE "$valid_pattern" "$File")

			if [[ $deleted_pattern -eq 0 ]];then
				echo -e "${GREEN}No Invalid entries.File is clean!${RESET}"
				rm -f "$tmp"
				return 0
			fi
			echo -e ""
			echo -e "${YELLOW}The following $deleted_pattern malformed entries will be deleted:${RESET}"
			echo
			grep -vE "$valid_pattern" "$File"
			echo -e ""
			readcolour
			read -p "Are you sure you want to delete these $deleted_pattern malformed entries? (y/n) : " confirm
			resetcolour

			if [[ $confirm =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
				grep -E "$valid_pattern" "$File" > "$tmp" && mv "$tmp" "$File"
				echo -e "${GREEN}Successfully deleted $deleted_pattern malformed entries.${RESET}"
			
			elif [[ $confirm =~ ^[nN](o|O)?[[:space:]]*$ ]];then
				echo -e "${CYAN}Deletion cancelled.${RESET}"
				rm -f "$tmp"
			else 
				clear
				draw
				echo -e "${RED}Invalid input!${RESET}"
				sleep 1
				main
			fi
			;;

		*) clear && draw && echo -e "${RED}Invalid option!${RESET}" && sleep 1; main ;;
	esac
}

#for log rotation

Rotation(){
	local backup="backup_$(date +%F_%H-%M-%S).tar.gz" tmp
	tmp=$(mktemp)
	cat "$File" > "$tmp"
	echo ""
	printf "Backing up history.txt"
	for i in {1..7}; do
		printf "."
		sleep 0.5
	done
	printf "\n"
	echo ""
	tar -czf "$backup" "$File"
	printf "%bSUCCESSFULLY COMPLETED%b\n" "$GREEN" "$RESET"
	echo ""
	printf "Updating history.txt"
	for i in {1..7}; do #for creating the animation effect
		printf "."
		sleep 0.5
	done
	printf "\n"
	echo ""
	printf "%bSUCCESSFULLY COMPLETED,history.txt now contains only the latest 10 enteries%b\n" "$GREEN" "$RESET"
	echo ""
	sleep 1
	 	#copying the history.txt to backup_history.txt
	tail -n10 "$tmp" > "$File" #appending the recent 10 lines to history.txt
	rm -f "$tmp"
	clear && draw && echo -e "${CYAN}Returning${RESET}" && sleep 1
}

#view by sorted timestamp
viewTime(){
	local ans
	echo -e "$CYAN"
	echo -e "1. Oldest data"
	echo -e "2. Latest data"
	echo -e "$RESET"
	readcolour
	read -p "You want to see the oldest data or the latest data first?(Enter number) : " ans
	resetcolour
	case $ans in
		1) sort -t ' ' -k1,1 "$File" | less ;;
		2) sort -rt ' ' -k1,1 "$File" | less ;;
		*) clear && draw && echo -e "${RED}Invalid option!!${RESET}" && sleep 1;return 1;;
	esac
	echo 
	clear && draw
	echo -e "${CYAN}Returning to main menu${RESET}" && sleep 1
	main
}


#view sorted history

viewSort(){
	local ans sorttt
	echo -e "$CYAN"
	printf "The file will be default sorted by timestamp\n"
	echo -e "$RESET"
	readcolour
	read -p "Do you want to further sort the file(y/n) :" ans
	resetcolour
	if [[ $ans =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
		clear && draw
		echo -e "$CYAN"
		echo -e "1. Username"
		echo -e "2. Timestamp"
		echo -e "3. score(largest first)"
		echo -e "4. Duration survived(longest first)"
		echo -e "$RESET"
		goback
		readcolour
		read -p "How do you want your result to be sorted by(Enter number): " sorttt
		resetcolour
		cleargoback "$sorttt"
		case $sorttt in
			1) sort -t ' ' -k3,3 "$File" | less ;;
			2) clear && draw && viewTime ;;
			3) sort -rnt '|' -k2,2 "$File" | less ;;
			4) sort -rnt '|' -k4,4 "$File" | less ;;
			*) echo -e "${RED}Invalid option!!${RESET}"; return 1 ;;
		esac
		clear && draw && echo -e "${CYAN}Returning to main menu${RESET}" && sleep 1 && main
		elif [[ $ans =~ ^[nN](o|O)?[[:space:]]*$ ]];then
			clear && draw && viewTime
		else 
			clear
			draw
			echo -e "${RED}Invalid input!${RESET}"
			sleep 1
			main
		fi
}

#function to exit the loop
EXIT(){
	readcolour
	read -p "Are you sure you want to exit? (y/n) : " ex
	resetcolour
	if [[ "$ex" =~ ^[yY] ]];then
		clear && draw
		echo -e "${CYAN}SUCCESSFULLY EXITED${RESET}" && exit 0 
	elif [[ "$ex" =~ ^[nN] ]];then
		clear && draw
		echo -e "${CYAN}Aborting${RESET}" && sleep 1
		return 1
	else 
		clear && draw
		echo -e "${RED}Invalid input${RESET}" && sleep 1
		return 
	fi
}


main(){
	while :;do								#to make the main menu loop, : is a command that always returns true...true can also be used
		

		if [[ ! -s "$File" ]];then
		echo -e "${RED}history.txt is now empty..EXITING${RESET}"
		exit 1
		fi
		clear
		draw
		

		echo -e "$GREEN"
		echo -e "$BOLD"
		echo -e "1. Query by username"
		echo -e "2. View recent games "
		echo -e "3. View analytics"
		echo -e "4. Delete entries"
		echo -e "5. Log rotation"
		echo -e "6. view by sorting"
		echo -e "7. Exit"
		echo -e "$RESET"
		readcolour
		read -p "What's on your mind today? : " choose
		resetcolour

		case $choose in
			1) 	clear
				draw
				Query ;;
			2) 	clear
				draw
				Recent ;;
			3) 	clear
				draw
				analytics ;;
			4) 	clear
				draw
				delete ;;
			5) 	clear
				draw
				Rotation ;;
			6) 	clear
				draw
				viewSort ;;
			7) 	clear
				draw
				EXIT ;;
			*) 	clear 
				draw
				echo -e "${RED}Invalid option!${RESET}"
				sleep 0.5
				clear 
				draw;;
		esac
	done
}


if [[ ! -s "$File" ]];then
	echo -e "${RED}History.txt is missing or empty${RESET}"
	exit 1
fi

sed -i 's/\r//g' "$File"

main