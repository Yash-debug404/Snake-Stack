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
	cut -d '|' -f1 "$File" | cut -d ' ' -f3- | sort | uniq | while read -r line; do
		echo -e "	-> $line"
	done
}

#used to filter by time(used in analytics)
availableTime(){
	local time line date ans start_time end_time i
	time=`cut -d '[' -f2 "$File" | cut -d ' ' -f1 | sort -rt '-' -k1,1 -k2,2 -k3,3 | uniq`			#extracting available dates with latest dates first
	echo -e "=============================="
	echo -e "${BLUE}	AVAILABLE DATES : ${RESET}"
	declare -a arr	#declaring array to store the date with indexes
	i=0
	for line in $time;do
		arr+=($line) #appending dates to the array
		((i++))
		echo "	${i}-> $line"
	done
	echo  
	echo -e "=============================="
	read -p "Select date (Enter number which is the index of the day you wanna choose) : " date

	if [[ "$date" =~ [^0-9]+$ || -z "${arr[date-1]}" ]]; then  #checks if the number inputed fits the format
        echo -e "${RED}Invalid input.${RESET}"
        return 1	#returns to the main menu if incorrect
    fi
	((date--))
	read -p "Do you want to filter by time range for "${arr[date]}"? (y/n) : " ans

	if [[ $ans =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then  #the condition returns true for a variety of cases for yes not just y
		echo -e "=============================="
		echo -e "Available TIMES on "${arr[date]}" :"

		#extracting times on that date
		grep "\["${arr[date]}" " "$File" | cut -d ']' -f1 | cut -d ' ' -f2 | sort -rt '-' -k1,1 -k2,2 -k3,3 | uniq | while read -r t; do
			echo "	-> $t"
		done
		echo -e "=============================="
		read -p "Start time (HH:MM:SS) : " start_time
		read -p "End time (HH:MM:SS)   : " end_time

		# Return as globals for later use

		FILTER_DATE="${arr[date]}"
		FILTER_START="$start_time"
		FILTER_END="$end_time"
		FILTER_MODE="range"
	else
		FILTER_DATE="${arr[date]}"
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
	echo -e "${YELLOW}    AVAILABLE USERNAMES : ${RESET}"
	available
	echo -e "=============================="
	read -p "Enter USERNAME : " user

	if ! grep -qE "] $user \|" "$File"; then    #if the entered username is not in the file returning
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
		print "==============================";
		MIN=INT_MAX
	}
	{
		score=$2+0 #to get score as an integer
		MAX = max(MAX,score)  #to get the max score
		MIN = min(MIN,score)  #to get the min total score
		sumSCORE += score;
		sumTIME += $4+0; #to get duration as an integer
		cause=$3;
		gsub(/^[ \t]+|[ \t]+$/,"",cause); 	#triming cause whitespaces
		count +=1;
		if( cause ~ /WALL/ ) countWALL += 1;
	}
	END {
		if(count == 0){
			print "No valid records found for the selected filter."
			exit
		} #adding a 28left padding for looks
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
		echo -e "${YELLOW}    AVAILABLE USERNAMES : ${RESET}"
		available
		echo -e "=============================="
        read -p "Enter USERNAME : "  user
		echo -e "=============================="

		echo ""

        if ! grep -qE "] $user \|" "$File"; then
                echo -e "${RED}Invalid Username${RESET}"
				echo ""
				return 1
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

	if [[ ! "$num" =~ ^[0-9]+$ ]];then		#if input is purely not a number
		echo -e "${RED}Please enter a valid number${RESET}"
		return 1
	fi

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
		*) echo -e "${RED}Invalid option!${RESET}"; return  1;;
	esac
}


delete(){
	local choice user deleted_count confirm ts rec_date rec_time matched_str
	tmp=$(mktemp) #making a temp. file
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
			deleted_count=$(grep -cE "\] $user \|" "$File") #getting the count of entries of choosen user

			if ! grep -qE "\] $user \|" "$File"; then
				echo -e "${RED}No entries found for '$user'.${RESET}"
				rm -f "$tmp"
				return 1
			fi
			echo 
			echo -e "${YELLOW}The following $deleted_count entries will be deleted for $user ${RESET}"
			grep -E "\] $user \|" "$File"
			read -p "Are you sure you want to delete these $deleted_count entries(y/n) : " confirm

			if [[ $confirm =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
				grep -vE "\] $user \|" "$File" > "$tmp" && mv "$tmp" "$File"  #deleting the lines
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

				case $FILTER_MODE in 	# the case filters all the lines to be deleted in append them to matched_str
					date)
						[[ "$rec_date" != "$FILTER_DATE" ]] && continue;;
					range)
						[[ "$rec_date" != "$FILTER_DATE" ]] && continue;
						timeInRange "$rec_time" "$FILTER_START" "$FILTER_END" || continue;;
				esac

				matched_str+="$line"$'\n'
			done < <(grep -E "\[$FILTER_DATE " "$File")  

			if [[ -z "$matched_str" ]]; then		#if string is empty
				echo -e "${RED}No entries found for the selected filter.${RESET}"
				rm -f "$tmp"
				return 1
			fi

			deleted_count=$(echo "$matched_str" | grep -c .)
			echo -e "${YELLOW}The following $deleted_count lines will be deleted.${RESET}"
			echo "$matched_str"
			read -p "Are you sure you want to delete these $deleted_count entries(y/n) : " confirm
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
				done < "$File" > "$tmp" && mv "$tmp" "$File"
				echo -e "${GREEN}SUCCESSFULLY DELETED${RESET}"
			else 
				echo -e "${CYAN}DELETION ABORTED${RESET}" 
				rm -f "$tmp"
			fi
			;;
		3)
			valid_pattern='^\[[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\] .* \| [0-9]+ \| [^"]+ \| [0-9]+$' #all lines statisfying [YYYY:MM:DD HH:MM:SS] NAME | score | cause | duration
			deleted_pattern=$(grep -cvE "$valid_pattern" "$File")

			if [[ $deleted_pattern -eq 0 ]];then
				echo -e "${GREEN}No Invalid entries.File is clean!${RESET}"
				rm -f "$tmp"
				return 0
			fi

			echo -e ""
			echo -e "${YELLOW}The following $deleted_pattern malformed entries will be deleted:${RESET}"
			grep -vE "$valid_pattern" "$File"
			echo -e ""
			read -p "Are you sure you want to delete these $deleted_pattern malformed entries? (y/n) : " confirm

			if [[ $confirm =~ ^[yY]([eE][sS]?)?[[:space:]]*$ ]]; then
				grep -E "$valid_pattern" "$File" > "$tmp" && mv "$tmp" "$File"
				echo -e "${GREEN}Successfully deleted $deleted_pattern malformed entries.${RESET}"
			else
				echo -e "${CYAN}Deletion cancelled.${RESET}"
				rm -f "$tmp"
			fi
			;;

		*) echo -e "${RED}Invalid option!${RESET}"; return 1 ;;
	esac
}

#for log rotation

Rotation(){
	local backup="backup_$File"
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
	for i in {1..7}; do #for creating the animation effect
		printf "."
		sleep 0.5
	done
	printf "\n"
	echo ""
	printf "%bSUCCESSFULLY COMPLETED,history.txt now contains only the latest 10 enteries%b\n" "$GREEN" "$RESET"
	echo ""
	cp "$File" "$backup" 	#copying the history.txt to backup_history.txt
	tail -n10 "$backup" > "$File"  #appending the recent 10 lines to history.txt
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
		*) echo -e "${RED}Invalid option!!${RESET}";return 1;;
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
			3) sort -rnt '|' -k2,2 "$File" | less ;;
			4) sort -rnt '|' -k4,4 "$File" | less ;;
			*) echo -e "${RED}Invalid option!!${RESET}"; return 1 ;;
		esac
	else 
		viewTime
	fi
}

#function to exit the loop
EXIT(){
	read -p "Are you sure you want to exit? (y/n) : " ex
	[[ $ex =~ ^[yY] ]] && echo -e "${RED}EXITED${RESET}" && exit 0 
	return 1
}

if [[ ! -s "$File" ]];then
	echo -e "History.txt is missing or empty"
	exit 1
fi

sed -i 's/\r//g' "$File"

while :;do								#to make the main menu loop, : is a command that always returns true...true can also be used
	
	echo -e "=============================="
	echo -e "${GREEN}   SNAKE GAME - MENU${RESET}"
	echo -e "=============================="
	echo -e "1. Query by username"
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
		7) EXIT ;;
		*) echo -e "${RED}Invalid option!${RESET}";;
	esac
done
