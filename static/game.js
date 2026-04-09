let username = "";
let startTime;

let startModal;
let gameOverModal;



const canva = document.getElementById("gameCanvas");
const cxt = canva.getContext("2d");
cxt.fillStyle = "black";
cxt.fillRect(0,0,canva.width,canva.height);
let box =20;

let snake = [{ x : Math.trunc(((canva.width/box)/2)*box) , y : Math.trunc(((canva.height/box)/2)*box)}];

let direction = "Right";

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

  startTime = Date.now();

  startModal.hide();

  // Hide landing screen
  document.getElementById("landingScreen").classList.add("d-none");

  // Show game screen
  document.getElementById("gameScreen").classList.remove("d-none");

  // Start game logic
  startGame();
}


document.addEventListener("keydown", (e) => {
    switch(e.code){
        case "KeyW":
        case "ArrowUp":
            direction = "Up";
            break;

        case "KeyS":
        case "ArrowDown":
            direction = "Down";
            break;

        case "KeyA":
        case "ArrowLeft":
            direction = "Left";
            break;

        case "KeyD":
        case "ArrowRight":
            direction = "Right";
            break;

    }
});

function snakechalna() {
  let head = {...snake[0]};

  if (direction === "Left") head.x -= box;
  if (direction === "Right") head.x += box;
  if (direction === "Up") head.y -= box;
  if (direction === "Down") head.y += box;

  snake.unshift(head);
  snake.pop();
}

function draw(){
    cxt.fillStyle = "black";
    cxt.fillRect(0,0,canva.width,canva.height);

    snake.forEach((part,index) => {
        if (index === 0) {
        cxt.fillStyle = "lime";

        cxt.beginPath();
        cxt.arc(
            part.x + box/2,  // center x
            part.y + box/2,  // center y
            box/2,           // radius
            0,
            Math.PI * 2
        );
        cxt.fill();

        cxt.lineWidth = 2;
        cxt.strokeStyle = "black";
        cxt.stroke();

    } else {
        // body
        cxt.fillStyle = "yellow";
        cxt.fillRect(part.x, part.y, box, box);

        cxt.lineWidth = 1;
        cxt.strokeStyle = "black";
        cxt.strokeRect(part.x, part.y, box, box);
    }

    });
}

function game(){
    snakechalna();
    draw();
}

function startGame() {
    setInterval(game,100);
}

// Game over
function gameOver(score, highscore, causeOfDeath) {
  const duration = Math.floor((Date.now() - startTime) / 1000);
  highscore = (score>highscore)?score:highscore;

  document.getElementById("finalScore").innerText = "Score: " + score;
  document.getElementById("highestScore").innerText = "Highest Score: " + highscore;
  document.getElementById("cause").innerText = "Cause: " + causeOfDeath;
  document.getElementById("duration").innerText = "Time Survived: " + duration + "s";

  // sendScore(score, highscore ,causeOfDeath, duration);

  gameOverModal.show();
}