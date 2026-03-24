from flask import Flask, request, jsonify, send_from_directory

app = Flask(__name__)

@app.route("/")
def yaku():
    return send_from_directory("static" , "index.html")


@app.route("/save_score" , methods=['POST'])
def validate():
    data = request.get_json()

    required=["name" , "score" , "cause" , "duration"]

    for item in required:
        if item not in data:
            return jsonify({"error" : f"missing{item}"})

