let username = "";
let startTime;

let startModal;
let gameOverModal;

window.onload = () => {
  startModal = new bootstrap.Modal(document.getElementById('startModal'));
  gameOverModal = new bootstrap.Modal(document.getElementById('gameOverModal'), {
  backdrop: 'static', // prevents coming out of modal by clicking anywhere outside it
  keyboard: false //prevents closing modal by Esc key
  });
};

let gameMode = "classic"; //default mode

function selectMode(mode){
    gameMode = mode;
    
    document.getElementById("btn-classic").classList.toggle("active", mode === "classic");
    document.getElementById("btn-beast").classList.toggle("active", mode === "beast");

    document.getElementById("rules-classic").classList.toggle("d-none", mode !== "classic");
    document.getElementById("rules-beast").classList.toggle("d-none", mode !== "beast");

    //theme change
    document.body.classList.toggle("beast-mode", mode === "beast");
}

// Open modal from landing page
function openStartModal() {
  startModal.show();
}

// Entering into the game
function enterGame() {
  username = document.getElementById("username").value || "Anonymous player";

  startModal.hide();

  // Hide landing screen
  document.getElementById("landingScreen").classList.add("d-none");

  // Show game screen
  document.getElementById("gameScreen").classList.remove("d-none");

  const logo = document.getElementById("logo");
  if(gameMode === "beast"){
    logo.src = "images/snake_logo_beast.png";
  } else {
    logo.src = "images/snake_logo_classic.png";
  }

  // Start game logic
  startGame(0);
}


const canva = document.getElementById("gameCanvas");
const cxt = canva.getContext("2d");
cxt.fillStyle = "black";
cxt.fillRect(0,0,canva.width,canva.height);
let box = 25;
let snake = [{ x : Math.trunc(((canva.width/box)/2)*box) , y : Math.trunc(((canva.height/box)/2)*box)}];
let direction = "Right";
let highscore = 0;

let gameStarted = false;

let isImmune = false; //immunity status
let gameSpeed = 200;
let spawnInterval;
let gameInterval;

let score = 0;

//golden apple
const goldenseb = new Image();
goldenseb.src = 'images/golden_apple.png';
goldenseb.onload = () => {
    console.log("Golden apple loaded");
};

let foods = [];

//FOOD TYPES
const FOOD_TYPES = {
    carrot: {
        emoji: "🥕",
        grow: 1,
        shrink: 0,
        effect: "none",
        lifetime: 8000
    },
    pumpkin_pie: {
        emoji: "🎃",
        grow: 3,
        shrink: 0,
        effect: "none",
        lifetime: 6000
    },
    golden_apple: {
        emoji: '🍎',
        grow: 0,
        shrink: 0,
        effect: "immunity",
        lifetime: 4000
    },
    H16_mess_food: {
        emoji: "👽",
        grow: 0,
        shrink: 2,
        effect: "none",
        lifetime: 5000
    },
    cosmic_gem: {
        emoji: "💎",
        grow: 0,
        shrink: 0,
        effect: "bonus",
        lifetime: 3000
    }
};

class Khana {
    constructor(x, y, type, lifetime) {
        this.x=x;
        this.y=y;
        this.type=type;
        this.lifetime=lifetime;
        this.spawntime=Date.now();
        this.size=0; //for popping animation
    }
    gayab(){
        return (Date.now()-this.spawntime)>this.lifetime;
    }
}

function isOnSnake(x,y){
    return snake.some(part => part.x === x && part.y === y);
}

function spawnFood(){
    const validtypes = Object.keys(FOOD_TYPES);

    // Giving different types of food different probabilities of spawning
    let floatvalue = Math.random();
    let i;
    
    if(gameMode === "classic"){
        if(floatvalue<0.55) i = 0; //carrot with 55% probability
        else if(floatvalue<0.85) i = 1; //pumpkin pie with 30% probability
        else i = 2; //golden apple with 15% probability
    }
    
    else{
        if(floatvalue<0.4) i = 0; //carrot with 40% probability
        else if(floatvalue<0.6) i = 1; //pumpkin pie with 20% probability
        else if(floatvalue<0.75) i = 2; //golden apple with 15% probability
        else if(floatvalue<0.95) i = 3; //Mess food with 20% probability
        else i =4; //cosmic gem with 5% probability
    }

    const type = validtypes[i];
    const foodie = FOOD_TYPES[type];

    let x,y;
    //generating positions until I get a valid one
    do{
        x = Math.floor(Math.random()*(canva.width/box))*box;
        y = Math.floor(Math.random()*(canva.height/box))*box;
    }while(isOnSnake(x,y) || foods.some(f => f.x === x && f.y === y));

    foods.push(new Khana(x, y, type, foodie.lifetime));
}

// removes expired food
function updateFood(){
    if(gameMode === "beast") foods = foods.filter(food => !food.gayab());

    //Food popping animation
    foods.forEach(food => {
        if(food.size<1) food.size+=0.05;
        else food.size=1;
    });
}

// to increase speed of snake with length
function updateSpeed(){
    
    if(gameMode === "classic") return;

    // 80ms = max speed cap at length of 256
    let speed = Math.max(80, 200 - Math.log2(snake.length)*15);

    if(speed !== gameSpeed){
        gameSpeed = speed;
        clearInterval(gameInterval);
        gameInterval = setInterval(game, gameSpeed);
    }
}

let immunityStart = 0;
let immunityTimeout = null;
const immunityDuration = 10000;

function applyFoodEffect(food){
    const foodie = FOOD_TYPES[food.type];
    
    // Grow snake
    if(foodie.grow!=0){
        for(let i=0; i<foodie.grow; i++){
            snake.push({...snake[snake.length-1]});
        }
        score += foodie.grow;
    }

    //Shrink snake
    if(foodie.shrink!=0 && !isImmune){
        for(let i=0; i<foodie.shrink; i++){
            snake.pop();
            if(snake.length<1) gameOver(score>=2?score-2:0, highscore, "MESS_FOOD");
            else continue;
        }
        score -= foodie.shrink;
    }

    //Immunity
    if(foodie.effect === "immunity"){
        isImmune = true;
        immunityStart = Date.now();

        if(immunityTimeout){
            clearTimeout(immunityTimeout);
        }

        immunityTimeout = setTimeout(() => isImmune = false, immunityDuration);
    }

    //cosmic gem
    if(foodie.effect === "bonus"){
        score += 10;
    }

    updateScore();
}

let ISdirectionChanged=false;

document.addEventListener("keydown", (e) => {

    if(ISdirectionChanged) return;

    switch(e.code){
        case "KeyW":
        case "ArrowUp":
            if(direction != "Down"){
                direction = "Up";
                ISdirectionChanged=true;
                break;
            }
            ISdirectionChanged=true;
            break;

        case "KeyS":
        case "ArrowDown":
            if(direction != "Up"){
                direction = "Down";
                ISdirectionChanged=true;
                break;
            }
            ISdirectionChanged=true;
            break;

        case "KeyA":
        case "ArrowLeft":
            if(direction != "Right"){
                direction = "Left";
                ISdirectionChanged=true;
                break;
            }
            ISdirectionChanged=true;
            break;

        case "KeyD":
        case "ArrowRight":
            if(direction != "Left"){
                direction = "Right";
                ISdirectionChanged=true;
                break;
            }
            ISdirectionChanged=true;
            break;
        }
    // console.log(e.code)
    setTimeout(()=>{
        ISdirectionChanged=false;
    },gameSpeed);
});

function snakechalna() {
  let head = {...snake[0]};

  if (direction === "Left") head.x -= box;
  if (direction === "Right") head.x += box;
  if (direction === "Up") head.y -= box;
  if (direction === "Down") head.y += box;

  //WALL COLLISION DEATH
  if(isImmune){
    if(head.x<0) head.x = canva.width-box;
    else if(head.x>=canva.width) head.x = 0;
    
    if(head.y<0) head.y = canva.height - box;
    else if(head.y>=canva.height) head.y = 0;
  }
  else{
    if(head.x<0 || head.y<0 || head.x>=canva.width || head.y>=canva.height){
        gameOver(score, highscore, "WALL");
        return;
    }
  }

  //SELF COLLISION DEATH
  if((snake.some(part => part.x === head.x && part.y === head.y)) && !isImmune){
    gameOver(score, highscore, "SELF");
    return;
  }

  snake.unshift(head);

  let ateFood = false; //check food collision

  for (let i=0; i<foods.length; i++){
    let food = foods[i];
    if (food.x===head.x && food.y===head.y){
        snake.pop();
        applyFoodEffect(food);
        foods.splice(i,1);
        ateFood=true;

        if(gameMode === "classic") spawnFood();

        break;
    }
  }

  updateSpeed(); //updating speed of snake

  if(!ateFood){
    snake.pop();
  }
}

function isBlinking(){
    if(!isImmune) return false;
    
    let immTimeElapsed = Date.now()-immunityStart;
    let immTimeLeft = immunityDuration-immTimeElapsed;

    //Blinking in last 3 seconds of immunity
    return immTimeLeft<=3000;

}

function draw(){
    cxt.fillStyle = "black";
    cxt.fillRect(0,0,canva.width,canva.height);

    cxt.save(); //after this whatever glow and blur is being added to snake will not apply to food as I have restored this state before drawing food

    //Snake
    snake.forEach((part,index) => {
        
        //coordinates of head
        let centerX = part.x + box/2;
        let centerY = part.y + box/2;

        let blinkOn;

        if(isBlinking()){
            blinkOn = Math.floor((Date.now()/250))%2==0;  //blink every 250 ms
        }

        //colour system
        let headColour;
        let bodyColour;
        
        if(gameMode === "classic"){
            if(isImmune){
                if(isBlinking() && !blinkOn){
                    headColour = "#00FF00";
                    bodyColour = "#32CD32";
                }
                else{ //this else block represents when snake is immune, not blinking and if blinking, in the on state  
                    headColour = "#00E5FF";
                    bodyColour = "#00FFFF";
                    
                    //glow
                    cxt.shadowColor = "#00FFFF";
                    cxt.shadowBlur = 15;
                }
            }
            else{
                headColour = "#00FF00";
                bodyColour = "#32CD32";
            }
        }

        else{
            if(isImmune){
                if(isBlinking() && !blinkOn){
                    headColour = "#FF4500";
                    bodyColour = "#CC2200";
                }
                else{ //this else block represents when snake is immune, not blinking and if blinking, in the on state  
                    headColour = "#FF0000";
                    bodyColour = "#FF2200";
                    
                    //glow
                    cxt.shadowColor = "#FF2200";
                    cxt.shadowBlur = 15;
                }
            }
            else{
                headColour = "#FF8C00";
                bodyColour = "#FF6A00";
            }
        }
        
        if (index === 0) {
        //head
        cxt.fillStyle = headColour;

        cxt.beginPath();
        cxt.arc(
            centerX,  // center x
            centerY,  // center y
            box/2,    // radius
            0,
            Math.PI * 2
        );
        cxt.fill();

        cxt.shadowBlur = 0;

        cxt.lineWidth = 2;
        cxt.strokeStyle = "black";
        cxt.stroke();

        //EYES
        cxt.fillStyle = "white";

        let offsetX = 5;
        let offsetY = 5;

        if (direction === "Right") {
            cxt.beginPath();
            cxt.arc(centerX + offsetX, centerY - offsetY, 4, 0, Math.PI * 2);
            cxt.arc(centerX + offsetX, centerY + offsetY, 4, 0, Math.PI * 2);
        }
        else if (direction === "Left") {
            cxt.beginPath();
            cxt.arc(centerX - offsetX, centerY - offsetY, 4, 0, Math.PI * 2);
            cxt.arc(centerX - offsetX, centerY + offsetY, 4, 0, Math.PI * 2);
        }
        else if (direction === "Up") {
            cxt.beginPath();
            cxt.arc(centerX + offsetX, centerY - offsetY, 4, 0, Math.PI * 2);
            cxt.arc(centerX - offsetX, centerY - offsetY, 4, 0, Math.PI * 2);
        }
        else if (direction === "Down") {
            cxt.beginPath();
            cxt.arc(centerX + offsetX, centerY + offsetY, 4, 0, Math.PI * 2);
            cxt.arc(centerX - offsetX, centerY + offsetY, 4, 0, Math.PI * 2);
        }
        cxt.fill();

        cxt.fillStyle = "black";

        if (direction === "Right") {
            cxt.beginPath();
            cxt.arc(centerX + offsetX, centerY - offsetY, 2, 0, Math.PI * 2);
            cxt.arc(centerX + offsetX, centerY + offsetY, 2, 0, Math.PI * 2);
        }
        else if (direction === "Left") {
            cxt.beginPath();
            cxt.arc(centerX - offsetX, centerY - offsetY, 2, 0, Math.PI * 2);
            cxt.arc(centerX - offsetX, centerY + offsetY, 2, 0, Math.PI * 2);
        }
        else if (direction === "Up") {
            cxt.beginPath();
            cxt.arc(centerX + offsetX, centerY - offsetY, 2, 0, Math.PI * 2);
            cxt.arc(centerX - offsetX, centerY - offsetY, 2, 0, Math.PI * 2);
        }
        else if (direction === "Down") {
            cxt.beginPath();
            cxt.arc(centerX + offsetX, centerY + offsetY, 2, 0, Math.PI * 2);
            cxt.arc(centerX - offsetX, centerY + offsetY, 2, 0, Math.PI * 2);
        }
        cxt.fill();
    }

    else {
        // body
        cxt.fillStyle = bodyColour;
        
        cxt.beginPath();
        cxt.roundRect(part.x, part.y, box, box, 6); //for rounded body segments
        cxt.fill();

        cxt.lineWidth = 2;

        if(gameMode === "classic"){
            if(isImmune){
                if(isBlinking() && !blinkOn){
                    cxt.strokeStyle = "#52E647";
                }
                else{
                    cxt.strokeStyle = "#66f5f5";
                }
            }
            else{ 
                cxt.strokeStyle = "#52E647";
            }
        }

        else{
            if(isImmune){
                if(isBlinking() && !blinkOn){
                    cxt.strokeStyle = "#CC2200";
                }
                else{
                    cxt.strokeStyle = "#FF4400";
                }
            }
            else{ 
                cxt.strokeStyle = "#FF6A00";
            }
        }

        cxt.stroke();
    }
    });

    cxt.restore(); //to reset(avoid glow leaks)

    //Foods
    foods.forEach(food => {
        const foodie = FOOD_TYPES[food.type];

        const foodcenterX = food.x+box/2;
        const foodcenterY = food.y+box/2;

        cxt.globalAlpha = 1;
        
        cxt.save();

        const scale = getFoodScale(food);

        // scale food in size
        cxt.translate(foodcenterX, foodcenterY);
        cxt.scale(scale, scale);
        cxt.translate(-foodcenterX, -foodcenterY);
    
        if(food.type === "golden_apple"){
            cxt.drawImage(goldenseb, food.x, food.y, box*1.2, box*1.2);
        }

        else{
            //emoji settings

            if(food.type === "cosmic_gem"){
            // draw glow behind the gem
                cxt.save();

                // outer glow
                let grad = cxt.createRadialGradient(foodcenterX, foodcenterY, 5, foodcenterX, foodcenterY, box * 0.9);
                grad.addColorStop(0, "rgba(180, 120, 255, 0.9)");
                grad.addColorStop(0.5, "rgba(120, 60, 255, 0.4)");
                grad.addColorStop(1, "rgba(0, 0, 0, 0)");
                cxt.fillStyle = grad;

                cxt.beginPath();
                cxt.arc(foodcenterX, foodcenterY, box * 0.9, 0, Math.PI * 2);
                cxt.fill();

                // sparkles
                for(let i = 0; i < 6; i++){
                    let angle = Math.random() * Math.PI * 2;
                    let r = box * (0.6 + Math.random() * 0.4);
                    let x = foodcenterX + Math.cos(angle) * r;
                    let y = foodcenterY + Math.sin(angle) * r;
                    let size = 1 + Math.random() * 2;

                    let hueShift = 150 + Math.random()*100;
                    cxt.fillStyle = `rgba(${hueShift},150,255, ${0.6 + Math.random()*0.4})`;
                    cxt.beginPath();
                    cxt.arc(x, y, size, 0, Math.PI * 2);
                    cxt.fill();
                }

                cxt.restore();
            }
            cxt.font = `${box}px Arial`;
            cxt.textAlign = "center";
            cxt.textBaseline = "middle";

            //draw emoji at center of grid cell
            cxt.fillText(foodie.emoji, food.x+box/2, food.y+box/2);
        }

        cxt.restore();
    });
}

function getFoodScale(foodie){
    
    if(gameMode === "classic") return 1;

    let foodTimeElapsed = Date.now()-foodie.spawntime;
    let foodTimeLeft = foodie.lifetime-foodTimeElapsed;
    
    // start oscillation in last 2 sec
    if(foodTimeLeft>2000) return 1;

    // decrease transparency as food is 
    const alpha = Math.max(0.3, foodTimeLeft / 500);
    cxt.globalAlpha = alpha;
    
    let t = (2000-foodTimeLeft)/2000;

    let freq = 5+t*10; // faster near end
    let amp = 0.2+t*0.2; // bigger near end

    return 1+Math.sin(Date.now()*0.01*freq)*amp;
}

function game(){
    if(!gameStarted || isGameOver) return;
    
    snakechalna();
    updateFood();
    draw();
}

document.addEventListener("keydown", handleStartKey);

let canStart = true;
function handleStartKey(e){
    if(!canStart) return;

    if (e.code === "Space" && !gameStarted){
        canStart = false;
        
        startTime = Date.now();
        updateScore();

        document.getElementById("gameScreen").classList.add("d-none");
        document.getElementById("gameBoard").classList.remove("d-none");

        gameStarted = true;
        
        // to prevent stacking
        clearInterval(gameInterval);
        if(gameMode === "beast"){
            clearInterval(spawnInterval);
        }

        spawnFood();

        if(gameMode === "beast"){
            spawnInterval = setInterval(spawnFood,4000);
        }
        gameInterval = setInterval(game,gameSpeed);
        
        setTimeout(() => {
            canStart = true;
        }, 300);
    }
}

function startGame(hs) {
    
    highscore = hs;
    isGameOver = false;
    gameStarted = false;

    score = 0;
    updateScore();

    //to reset the game
    snake = [{ x : Math.trunc(((canva.width/box)/2)*box) , y : Math.trunc(((canva.height/box)/2)*box)}];
    direction = "Right";
    foods = []; //clear leftover food on restart
}

let isGameOver = false;

// Game over
function gameOver(sc, hs, causeOfDeath) {
    if(isGameOver) return; //to avoid double calls to function
    
    gameStarted = false;
    isGameOver = true;

    clearInterval(gameInterval); //stop main game loop
    clearInterval(spawnInterval); //stop food spawning

    const duration = Math.floor((Date.now() - startTime) / 1000);
    highscore = (sc>hs)?sc:hs;

    let gameOverMessage = document.getElementById("modal-title");

    if(sc<=hs){
        gameOverMessage.innerHTML = "Game Over💀";
    }
    else {
        gameOverMessage.innerHTML = "New Highscore🎉";
    }

    const now = new Date();
    const timeString = now.toLocaleTimeString([], {hour: '2-digit', minute:'2-digit', second:'2-digit'});
    const dateString = now.toLocaleDateString([], {day:'2-digit', month:'short', year:'numeric'});

    document.getElementById("finalScore").innerText = "Score: " + sc;
    document.getElementById("highestScore").innerText = "Highest Score: " + highscore;
    document.getElementById("cause").innerText = "Cause: " + causeOfDeath;
    document.getElementById("duration").innerText = "Time Survived: " + duration + "s";
    document.getElementById("timestamp").innerText = `${dateString}, ${timeString}`;

    sendScore(sc, causeOfDeath, duration, username, gameMode);
    
    gameOverModal.show();
}

const playagainButton = document.getElementById("restart button");
playagainButton.addEventListener('click',restartGame);

function restartGame(){

    //hide gameOverModal
    gameOverModal.hide();

    updateHighScore();

    document.getElementById("gameScreen").classList.remove("d-none");
    document.getElementById("gameBoard").classList.add("d-none");

    startGame(highscore);
}

const Score = document.getElementById('score');

function updateScore(){
    Score.textContent = score.toString().padStart(3, '0');
}

const HighScore = document.getElementById('highScore');

function updateHighScore(){
    HighScore.textContent = highscore.toString().padStart(3,'0');
    // document.getElementById("session-highscore").innerText = "High Score: " + highscore.toString().padStart(3,'0');
}

async function sendScore(sc, cause, dur, username, gameMode) {
  try {
    const response = await fetch("http://127.0.0.1:5000/save_score", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json"
      },
      body: JSON.stringify({
        name: username,
        score: sc,
        cause: cause,
        duration: dur,
        mode: gameMode
      })
    });

    if (!response.ok) {
      throw new Error(`Server error: ${response.status} ${response.statusText}`);
    }

    const data = await response.json();
    console.log("Score saved successfully:", data);
    return data;

  } catch (error) {
    console.error("Failed to save score:", error.message);
    return null;
  }
}
/*animation for particles */
 /* ── PARTICLES ── */
    const pContainer = document.getElementById('particles');
    for (let i = 0; i < 30; i++) {
      const p = document.createElement('div');
      p.className = 'particle';
      p.style.cssText = `
        left: ${Math.random() * 100}%;
        width: ${Math.random() * 3 + 1}px;
        height: ${Math.random() * 3 + 1}px;
        animation-duration: ${Math.random() * 15 + 8}s;
        // animation-delay: ${Math.random() * 2}s;
        if( mode === "classic" ) {background: ${Math.random() > 0.5 ? '#00ff88' : '#00e5ff'};}
        else {background: ${Math.random() > 0.5 ? '#ff6a00' : '#f30b1f'};}
      `;
      pContainer.appendChild(p);
    }