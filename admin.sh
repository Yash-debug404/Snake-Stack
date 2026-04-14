#!/bin/bash

RED='\e[31m'
GREEN='\e[32m'
YELLOW='\e[33m'
BLUE='\e[34m'
CYAN='\e[36m'
BOLD='\e[1m'
RESET='\e[0m'
File=history.txt
MaximumSCORE=1000

#function to list available usernames
available(){ 
	cut -d ']' -f2 "$File" | cut -d ' ' -f2 | sort | uniq | while read -r line; do
		echo -e "	-> $line"
	done
}

#used to filter by time(used in analytics)
availableTime(){
	local time line date ans start_time end_time
	time=`cut -d '[' -f2 "$File" | cut -d ' ' -f1 | sort -rt '-' -k3,3 -k2,2 | uniq`			#extracting available dates with latest dates first
	echo -e "=============================="
	echo -e "	AVAILABLE DATES : "
	for line in $time;do
		echo "	-> $line"
	done
	echo -e "=============================="
	read -p "Select date (YYYY-MM-DD) : " date

	if ! echo "$time" | grep -qx "$date"; then
        echo -e "${RED}Invalid date.${RESET}"
        return 1
    fi

	read -p "Do you want to filter by time range for $date? (y/n) : " ans
	if [[ $ans =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
		echo -e "=============================="
		echo -e "Available TIMES on $date :"
		#extracting times on that date
		grep "\[$date " "$File" | cut -d ']' -f1 | cut -d ' ' -f2 | sort -r -k1,1 -k2,2 -k3,3 | uniq | while read -r t; do
			echo "	-> $t"
		done
		echo -e "=============================="
		read -p "Start time (HH:MM:SS) : " start_time
		read -p "End time (HH:MM:SS)   : " end_time

		# Return as globals for later use

		FILTER_DATE="$date"
		FILTER_START="$start_time"
		FILTER_END="$end_time"
		FILTER_MODE="range"
	else
		FILTER_DATE="$date"
		FILTER_START=""
		FILTER_END=""
		FILTER_MODE="date"
	fi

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
	local user ans ts rec_date rec_time
	echo -e "=============================="
	echo -e "    AVAILABLE USERNAMES : "
	available
	echo -e "=============================="
	read -p "Enter USERNAME : " user

	if ! grep -qE "] $user \|" "$File"; then
        echo -e "${RED}Invalid username.${RESET}"
        return 1
    fi

	read -p "Do you want to filter by time?(y/n) : " ans

	if [[ $ans =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
		# Reset global variables before calling
		FILTER_DATE="" FILTER_START="" FILTER_END="" FILTER_MODE=""
		availableTime || return 1
	else 
		FILTER_MODE="none"
	fi
	grep -E "] $user \|" "$File" | while read -r line; do
		#extract date and time
		ts=$(echo $line | grep -oE "\[[^]]*\]" | sed 's/[][]//g')
		rec_date=$(echo "$ts" | cut -d ' ' -f1)							#recorded date
		rec_time=$(echo "$ts" | cut -d ' ' -f2)							#recorded time

		case "$FILTER_MODE" in
			date)
				[[ "$rec_date" != "$FILTER_DATE" ]] && continue ;;
			range)
				[[ "$rec_date" != "$FILTER_DATE" ]] && continue 
				timeInRange "$rec_time" "$FILTER_START" "$FILTER_END" || continue ;;
		esac

		echo "$line"
	done | awk -v user="$user" -v INT_MAX="$MaximumSCORE" '
	function max(a,b){
		if(a>b) return a;
		else return b;
	}
	function min(a,b){
		if(a>b) return b;
		else return a;
	}
	BEGIN{
		print "==============================";
		MIN=INT_MAX
	}
	{
		score=$5+0
		MAX = max(MAX,score)
		MIN = min(MIN,score)
		sumSCORE += score;
		sumTIME += $9+0;
		count +=1;
		if( $7=="WALL" ) countWALL += 1;
	}
	END {
		if(count == 0){
			print "No valid records found for the selected filter."
			exit
		}
		printf "%-28s %s\n","User:",user
		printf "%-28s %d\n","Total games:",count
		printf "%-28s %d\n","Max score:",MAX
		printf "%-28s %d\n","Min score:",MIN
		printf "%-28s %.2f\n","Mean score:",sumSCORE/count
		printf "%-28s %.2f\n","Avg duration survived:",sumTIME/count
		printf "%-28s %.2f\n","Wall death %:", (countWALL/count)*100
		printf "%-28s %.2f\n","Self death %:", ((count-countWALL)/count)*100
	}
	'
}

#filtering by time stamp
analyseByTimestamp() {
	FILTER_DATE="" FILTER_START="" FILTER_END="" FILTER_MODE=""
	availableTime || return 1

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
		print "=============================="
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
	gsub(/^[ \t]+|[ \t]+$/,"",cause) 	#triming cause
	if (mode == "range" && !timeInRange(rec_time)){next;}

	# calculating global score

	if(count==0) MIN=INT_MAX;			#initializing MIN
	sumSCORE += score; 					
	sumDURATION += duration 
	count += 1
	if( cause ~ /WALL/ ) countWALL+=1;	#calculating fraction wall death
	MAX = max(MAX,score);
	MIN = min(MIN,score);

	#calculating user data

	if( countUSER[user]==0 ) minUSER[user]=INT_MAX;
	scoreUSER[user] += score; 			
	USER[user]=user
	countUSER[user]+=1;
	durationUSER[user] += duration;
	wall[user] += (cause ~ /WALL/) ? 1 : 0;
	maxUSER[user]=max(maxUSER[user],scoreUSER[user]);
	minUSER[user]=min(minUSER[user],scoreUSER[user]);
  	}
	END{
		print "----Global analytics----"
		print ""
		if(count == 0) {print "No record for the given filter";exit;}
		printf "%-28s %d\n","Total games:",count;
		printf "%-28s %d\n","Max score:", MAX;
		printf "%-28s %d\n","Min score:", MIN;
		printf "%-28s %.2f\n","Mean score:", sumSCORE/count;
		printf "%-28s %.2f\n","Avg duration survived:", sumDURATION/count;
		printf "%-28s %.2f\n","Wall death %:", (countWALL/count)*100;
		printf "%-28s %.2f\n","Self death %:" ,((count-countWALL)/count)*100;
		print ""
		print "=============================="
		print "PER USER"
		print "=============================="
		print ""
		printf "%-15s %-8s %-12s %-12s %-12s %-15s %-12s\n","User","Count","Max score","Min score","Mean Score","Avg Duration","Wall Death %";
		print "----------------------------------------------------------------------------------------------";
		for (u in USER){
		printf "%-15s %-8d %-12.2f %-12.2f %-12.2f %-15.2f %-12s\n",   #printing per user data
		u,
		countUSER[u],
		maxUSER[u],
		minUSER[u],
		(scoreUSER[u]/countUSER[u]),
		durationUSER[u]/countUSER[u],
		((wall[u]/countUSER[u])*100)"%";
		}
		print "----------------------------------------------------------------------------------------------";
	}

	'
}

#Full file analytics
analyseENTIREfile(){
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
	print "=============================="
	print ""
	}
	{
	split($1,a," ") #splitting first field
	user=a[3]
	score = $2+0;
	duration = $4+0;
	cause = $3					#cause of death is a string
	gsub(/^[ \t]+|[ \t]+$/,"",cause) 	#triming cause

	#calculating global data

	if(count==0) MIN=INT_MAX
	sumSCORE += score; 					
	sumDURATION += duration;
	count += 1;
	countWALL += (cause ~ /WALL/) ? 1 : 0;
	MAX = max(MAX,score);
	MIN = min(MIN,score);

	#calculating user data

	if( countUSER[user]==0 ) minUSER[user]=INT_MAX;
	USER[user]=user;
	countUSER[user]+=1;
	durationUSER[user]+=duration;
	scoreUSER[user]+=score;
	wall[user]+= (cause ~ /WALL/) ? 1 : 0;
	maxUSER[user]=max(maxUSER[user],scoreUSER[user]);
	minUSER[user]=min(minUSER[user],scoreUSER[user]);
	}
	END {
		print "----Global analytics----"
		print ""
		if(count == 0) {print "No DATA is present in the file";exit;}
		printf "%-28s %d\n","Total games:",count;
		printf "%-28s %d\n","Max score:", MAX;
		printf "%-28s %d\n","Min score:", MIN;
		printf "%-28s %.2f\n","Mean score:", sumSCORE/count;
		printf "%-28s %.2f\n","Avg duration survived:", sumDURATION/count;
		printf "%-28s %.2f\n","Wall death %:", (countWALL/count)*100;
		printf "%-28s %.2f\n","Self death %:" ,((count-countWALL)/count)*100;
		print "=============================="
		print "PER USER"
		print "=============================="
		printf "%-15s %-8s %-12s %-12s %-12s %-15s %-12s\n","User","Count","Max score","Min score","Mean Score","Avg Duration","Wall Death %";
		print "----------------------------------------------------------------------------------------------";
		for (u in USER){
		printf "%-15s %-8d %-12.2f %-12.2f %-12.2f %-15.2f %-12s\n",   #printing per user data
		u,
		countUSER[u],
		maxUSER[u],
		minUSER[u],
		(scoreUSER[u]/countUSER[u]),
		durationUSER[u]/countUSER[u],
		((wall[u]/countUSER[u])*100)"%";
		}
		print "----------------------------------------------------------------------------------------------";
	}
	' "$File"
}


#to query about a given username
Query(){
		local user
		echo -e "=============================="
		echo -e "    AVAILABLE USERNAMES : "
		available
		echo -e "=============================="
        read -p "Enter USERNAME : "  user
		echo -e "=============================="

		echo ""

        if ! grep -qE "] $user \|" "$File"; then
                echo -e "Invalid Username"
				exit 1
        fi

        echo -e "---- Records for $user ----"
		echo -e ""
       
		grep -E "] $user \|" "$File" | sort -rt ']' -k1,1 | awk -F'[|]' '									#using awk for stlyish printing
		BEGIN{
		printf "%-15s %-15s %-8s %-8s %-8s\n","DATE","TIME","SCORE","CAUSE","DURATION";			
		print "------------------------------------------------------------"
		}
		{
		split($1,a," ")
		sub(/\[/,"",a[1])
		sub(/\]/,"",a[2])
		score = $2+0
		cause=$3
		duration = $4+0
		sub(/^[ \t]+|[ \t]+$/,"",cause)		#trimming cause
		printf "%-15s %-15s %-8d %-8s %-8d\n",a[1],a[2],score,cause,duration;
		}
		'

		echo ""
        echo -e "------------------------------------------------------------"
}

Recent(){
	local num
	echo -e "=============================="
	read -p "Number of lines you wanna view : " num
	sort -rt ']' -k1,1 "$File" | head -n $num | less
	echo -e "Thank you for visiting"
	echo -e "=============================="	
}

analytics(){
	local num
	echo -e "=============================="
	echo ""
	echo -e "NAME : 		1"
	echo -e "TIMESTAMP : 	2"
	echo -e "ENTIRE FILE : 	3"
	echo ""
	echo -e "=============================="
	read -p "How do you want to filter the analytics?(Enter Number) : " num
	case $num in
		1) analyseByname ;;
		2) analyseByTimestamp ;;
		3) analyseENTIREfile ;;
		*) echo -e "${RED}Invalid option!${RESET}"
	esac
}


delete(){
	local choice user deleted_count confirm ts rec_date rec_time matched_str
	tmp=$(mktemp)
	echo -e "=============================="
	echo -e "	DELETE ENTRIES"
	echo -e "=============================="
	echo -e "1. Delete by username"
	echo -e "2. Delete by Timestamp"
	echo -e "3. Delete by Invalid entries"
	echo -e "=============================="
	read -p "Choose option(Enter number) : " choice
	
	case $choice in
		1)
			echo -e "=============================="
			echo -e "    AVAILABLE USERNAMES"
			available
			echo -e "=============================="
			read -p "Enter username : " user
			deleted_count=$(grep -cE "\] $user \|" "$File")
			echo ""
			echo -e "${YELLOW}The following $deleted_count entries will be deleted for $user ${RESET}"
			grep -E "\] $user \|" "$File"
			read -p "Are you sure you want to delete these $deleted_count entries(y/n) : " confirm
			if [[ $confirm =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
				grep -vE "\] $user \|" "$File" > "$tmp" && mv "$tmp" "$File"
				echo -e ""
				echo -e "${GREEN}SUCCESSFULLY DELETED${RESET}"
			else
				echo -e "${CYAN}DELETION ABORTED${RESET}"
				rm -f "$tmp"
			fi ;;

		2)
			FILTER_DATE="" FILTER_START="" FILTER_END="" FILTER_MODE=""
			availableTime || { rm -f "$tmp"; return 1; }
			echo -e "=============================="
			matched_str=""
			while read -r line; do
				ts=$(echo "$line" | grep -oE "\[[^]]*\]" | sed 's/[][]//g')  #getting only the times
				rec_date=$(echo "$ts" | cut -d ' ' -f1)				#recorded date
				rec_time=$(echo "$ts" | cut -d ' ' -f2)				#recorded time
				if timeInRange "$rec_time" "$FILTER_START" "$FILTER_END" ;then
					matched_str+="$line"$'\n'
				fi
			done < <(grep -E "\[$FILTER_DATE " "$File")
			
			;;


		*) echo -e "${RED}Invalid option!${RESET}"; exit ;;
	esac
}



#for log rotation

Rotation(){
	echo -e "=============================="
	echo ""
	printf "Backing up history.txt"
	for i in {1..7}; do
		printf "."
		sleep 0.5
	done
	printf "\n"
	echo ""
	printf "%bSUCCESSFULLY COMPLETED%b\n" "$GREEN" "$RESET"
	echo ""
	printf "Updating history.txt"
	for i in {1..7}; do
		printf "."
		sleep 0.5
	done
	printf "\n"
	echo ""
	printf "%bSUCCESSFULLY COMPLETED,history.txt now contains only the latest 10 enteries%b\n" "$GREEN" "$RESET"
	echo ""
	cp history.txt backup_history.txt
	head -n5 "backup_$File" > history.txt
}

#view by sorted timestamp
viewTime(){
	local ans
	echo -e "=============================="
	echo -e "1. Oldest data"
	echo -e "2. Latest data"
	echo -e "=============================="
	read -p "You want to see the oldest data or the latest data first?(Enter number) : " ans
	case $ans in
		1) sort -t ' ' -k1,1 "$File" | less ;;
		2) sort -rt ' ' -k1,1 "$File" | less ;;
		*) echo -e "${RED}Invalid option!!${RESET}";exit ;;
	esac
	echo -e "=============================="
	echo -e "${CYAN}Thanks for visiting${RESET}"
}


#view sorted history
viewSort(){
	local ans sorttt
	echo -e "=============================="
	printf "The file will be default sorted by timestamp\n"
	read -p "Do you want to further sort the file(y/n) :" ans
	if [[ $ans =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
		echo -e "=============================="
		echo -e "1. Username"
		echo -e "2. Timestamp"
		echo -e "3. score(largest first)"
		echo -e "4. Duration survived(longest first)"
		echo -e "=============================="
		read -p "How do you want your result to be sorted by(Enter number): " sorttt
		case $sorttt in
			1) sort -t ' ' -k3,3 "$File" | less ;;
			2) viewTime ;;
			3) sort -rnt ' ' -k5,5 "$File" | less ;;
			4) sort -rnt ' ' -k9,9 "$File" | less ;;
			*) echo -e "${RED}Invalid option!!${RESET}"; exit ;;
		esac
	else 
		viewTime
	fi
}


if [[ ! -s "$File" ]];then
	echo -e "History.txt is missing or empty"
	exit 1
fi

echo -e "=============================="
echo -e "   SNAKE GAME - MENU"
echo -e "=============================="
echo -e "1. Query by user name"
echo -e "2. View recent games "
echo -e "3. View analytics"
echo -e "4. Delete entries"
echo -e "5. Log rotation"
echo -e "6. view by sorting"
echo -e "7. Exit"
echo -e "=============================="

read -p "What's on your mind today? : " choose

case $choose in
	1) Query ;;
	2) Recent ;;
	3) analytics ;;
	4) delete ;;
	5) Rotation ;;
	6) viewSort ;;
	7) Exit ;;
	*) echo -e "${RED}Invalid option!${RESET}";;
esac
