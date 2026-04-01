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
  startTime = Date.now();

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
