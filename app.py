from flask import Flask, request, jsonify, send_from_directory
from datetime import datetime as dt
app = Flask(__name__)

@app.route("/")
def yaku():
    return send_from_directory("static" , "index.html")


@app.route("/<path:filename>")
def static_files(filename):
    return send_from_directory("static", filename)


@app.route("/save_score" , methods=['POST'])
def validate():
    data = request.get_json()

    required=["name" , "score" , "cause" , "duration","mode"]

    for item in required:
        if item not in data:
            return jsonify({"error" : f"missing {item}"}) , 400
    now  = dt.now()
    t = now.strftime("%Y-%m-%d %H:%M:%S")
    output = f"[{t}] {data['name']} | {data['score']} | {data['cause']} | {data['duration']} | {data['mode']}\n"
    with open("history.txt","a") as f:
        f.write(output)
    return jsonify({"message" : "Save was successful"}),200

if __name__ == '__main__':
    app.run(host="127.0.0.1", port=5000, debug=True)
