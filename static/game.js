let username = "";
let startTime;

let startModal;
let gameOverModal;

window.onload = () => {
  startModal = new bootstrap.Modal(document.getElementById('startModal'));
  gameOverModal = new bootstrap.Modal(document.getElementById('gameOverModal'));
};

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
let gameSpeed = 10;
let spawnInterval;
let gameInterval;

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
    if(floatvalue<0.4) i = 0; //carrot with 40% probability
    else if(floatvalue<0.6) i = 1; //pumpkin pie with 20% probability
    else if(floatvalue<0.75) i = 2; //golden apple with 15% probability
    else i = 3; //Mess food with 25% probability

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
    foods = foods.filter(food => !food.gayab());

    //Food popping animation
    foods.forEach(food => {
        if(food.size<1) food.size+=0.05;
        else food.size=1;
    });
}

// to increase speed of snake with length
function updateSpeed(){
    // 80ms = max speed cap at length of 256
    let speed = Math.max(80, 200 - Math.log2(snake.length)*15);

    if(speed !== gameSpeed){
        gameSpeed = speed;
        clearInterval(gameInterval);
        gameInterval = setInterval(game, gameSpeed);
    }
}

function applyFoodEffect(food){
    const foodie = FOOD_TYPES[food.type];
    
    // Grow snake
    if(foodie.grow!=0){
        for(let i=0; i<foodie.grow; i++){
            snake.push({...snake[snake.length-1]});
        }
    }

    //Shrink snake
    if(foodie.shrink!=0 && !isImmune){
        for(let i=0; i<foodie.shrink; i++){
            snake.pop();
            if(snake.length<1) gameOver(0, highscore, "MESS_FOOD");
            else continue;
        }
    }

    //Immunity
    if(foodie.effect === "immunity"){
        isImmune = true;
        setTimeout(() => isImmune = false, 10000);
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
  console.log(direction)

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
        gameOver(snake.length-1, highscore, "WALL");
        return;
    }
  }

  //SELF COLLISION DEATH
  if((snake.some(part => part.x === head.x && part.y === head.y)) && !isImmune){
    gameOver(snake.length-1, highscore, "SELF");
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
        break;
    }
  }

  updateSpeed(); //updating speed of snake

  if(!ateFood){
    snake.pop();
  }
}

function draw(){
    cxt.fillStyle = "black";
    cxt.fillRect(0,0,canva.width,canva.height);

    //Snake
    snake.forEach((part,index) => {
        
        //coordinates of head
        let centerX = part.x + box/2;
        let centerY = part.y + box/2;

        //colour system
        let headColour = isImmune?"#00E5FF":"#00FF00";
        let bodyColour = isImmune?"#00FFFF":"#32CD32";
        
        if (index === 0) {
        //head
        cxt.fillStyle = headColour;

        //glow when immune
        if(isImmune){
            cxt.shadowColor = "#00FFFF";
            cxt.shadowBlur = 15;
        }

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
        if(!isImmune){
            cxt.strokeStyle = "#52E647";
        }
        else{ 
            cxt.strokeStyle = "#66f5f5";
        }
        cxt.stroke();

    }
    });

    //Foods
    foods.forEach(food => {
        const foodie = FOOD_TYPES[food.type];
        
        if(food.type === "golden_apple"){
            cxt.drawImage(goldenseb, food.x, food.y, box, box);
        }
        else{
            //emoji settings
            cxt.font = `${box}px Arial`;
            cxt.textAlign = "center";
            cxt.textBaseline = "middle";

            //draw emoji at center of grid cell
            cxt.fillText(foodie.emoji, food.x+box/2, food.y+box/2);
        }
    });
}

function game(){
    snakechalna();
    updateFood();
    draw();
}

let initial = false;
function startGame(hs) {
    highscore = hs;

    initial = false;
    isGameOver = false;

    //to reset the game
    snake = [{ x : Math.trunc(((canva.width/box)/2)*box) , y : Math.trunc(((canva.height/box)/2)*box)}];
    direction = "Right";

    document.addEventListener("keydown", (e) => {
        if(initial) return;
        switch(e.code){
            case "Space":
                
                startTime = Date.now();
                updateScore();

                document.getElementById("gameScreen").classList.add("d-none");
                document.getElementById("gameBoard").classList.remove("d-none");

                gameStarted = true;

                if(gameStarted && !initial){
                spawnFood();
                spawnInterval = setInterval(spawnFood,4000);
                gameInterval = setInterval(game,gameSpeed);
                initial = true;
            }
                break;
        }
    });
}

let isGameOver = false;

// Game over
function gameOver(score, hs, causeOfDeath) {
    if(isGameOver) return; //to avoid double calls to function
    
    gameStarted = false;
    isGameOver = true;

    clearInterval(gameInterval); //stop main game loop
    clearInterval(spawnInterval); //stop food spawning

    const duration = Math.floor((Date.now() - startTime) / 1000);
    highscore = (score>hs)?score:hs;

    let gameOverMessage = document.getElementById("modal-title");
    if(score<=hs){
        gameOverMessage.innerHTML = "Game Over💀";
    }
    else {
        gameOverMessage.innerHTML = "New Highscore🎉";
    }

    document.getElementById("finalScore").innerText = "Score: " + score;
    document.getElementById("highestScore").innerText = "Highest Score: " + highscore;
    document.getElementById("cause").innerText = "Cause: " + causeOfDeath;
    document.getElementById("duration").innerText = "Time Survived: " + duration + "s";

    sendScore(score, causeOfDeath, duration, username);
    
    gameOverModal.show();
}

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
    let currentScore = snake.length-1;
    Score.textContent = currentScore.toString().padStart(3, '0');
}

const HighScore = document.getElementById('highScore');

function updateHighScore(){
    HighScore.textContent = highscore.toString().padStart(3,'0');
}

async function sendScore(sc, cause, dur, username) {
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
        duration: dur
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
