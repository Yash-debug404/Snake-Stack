# Snake-Glitch

Snake-Glitch is a browser-based snake game with 2modes, dyanmic UI and backend logic using FLASK and BASH.


---

## 🛠️ Installation

### Prerequisites

* Python version 3.10.12
* pip

### dependencies

* flask

### Setup

```bash
# clone repo
git clone https://github.com/Yash-debug404/Snake-Stack.git #if using https
git clone git@github.com:Yash-debug404/Snake-Stack.git     #if using SSH
cd Snake-Stack

# install dependencies
pip install -r requirements.txt
```

---

## ▶️ Running the Project

```bash
# example
python3 app.py  #For running the local server http://127.0.0.1:5000
bash admin.sh   #For running the admin script
```

Explain briefly what happens after running.

---
### Format of data in history.txt
* [YYYY HH:MM:SS] username | score | cause of death | duration | mode selected

* EXAMPLE:
 * [2025-06-16 16:18:49] Herobrine | 34 | WALL | 100 | classic
 * [2025-06-16 16:25:21] Notch | 73 | SELF | 210 | beast

## 📁 Project Structure

```
## 📁 Project Structure

.
├── app.py                 # Flask backend (Launching the server and connecting the frontend with the bash script)
├── admin.sh               # Admin script              
├── history.txt            # Main log file storing userdata
├── README.md              # README
├──report.pdf             # Project documentation
├──report.tex             # latex for report.pdf
├──requirement.txt         # listing all the dependencies
├── .gitignore             # Git ignore rules
├── Makefile             # makefile for latex
├── static/                # Frontend 
│   ├── index.html        
│   ├── style.css   
|   ├── bootstrap.css 
│   ├── game.js            
│   ├── bootstrap.js            
│   └── images/ 
            ├──  golden_apple.png      
            ├──  snake_logo_beast.png     
            └──  snake_logo_classic.png      

```



---

##  MEMBERS

* Yash kumar
* Hans daruka