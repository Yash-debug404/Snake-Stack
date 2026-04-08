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
  startGame();
}


function startGame() {
  // Snake logic here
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
