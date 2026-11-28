from flask import Flask, request, send_from_directory
from google import genai
import chromadb
from pypdf import PdfReader
from routes.health import *
from testsuite.test_runner import *

client = genai.Client()


app = Flask(__name__)

# health api
app.register_blueprint(health_bp)

# home page
@app.route("/docbrief")
def home():
    return send_from_directory(".", "index.html")


def pdf_to_txt(pdf_path):
    reader = PdfReader(pdf_path)
    text = ""
    for page in reader.pages:
        # Check if text exists on the page before adding
        page_text = page.extract_text()
        if page_text:
            text += page_text + "\n" 
    return text


    #DefaultEmbedding model
def gemini_response(filecontent):
    try:
        response = client.models.generate_content(
            model='gemini-3.8-flash',
            contents=f'Give five bullet point summary on: {filecontent}',
        )
        content=response.text
        return content
    except Exception as e:
        return f"Error: {str(e)}"


def gemini_answer_to_quetions(chromadb_result):
    try:
        response = client.models.generate_content(
            model='gemini-3.8-flash',
            contents=f'answer the question: {question}\n'
            f"Use only this document context. If it does not contain the answer, say so:\n{chromadb_result}",
        )
        global answer
        answer=response.text
        return answer
    except Exception as e:
        return f"Error: {str(e)}"



#n_results
#backend theory
def chromadb_response(filecontent, question):
    chroma_client = chromadb.PersistentClient(path="./chroma_db")
    collection = chroma_client.get_or_create_collection(name="project_collection")
    
    #chunks = [chunk.strip() for chunk in filecontent.split("\n") if chunk.strip()]
    chunks = [chunk.strip() for chunk in filecontent.split(".") if chunk.strip()]
    ids = [f"id_{i}" for i in range(len(chunks))]
    metadatas = [{"source": "test1"} for _ in chunks]

    collection.add(
        documents=chunks,
        metadatas=metadatas,
        ids=ids
    )
    content = collection.query(
    query_texts=[question],
    n_results=5
    )
    return "\n".join(content["documents"][0])


@app.route("/upload", methods=["POST"])
def upload():
    global filecontent
    file = request.files["document"]
    if file.filename.endswith(".txt"):
        print("Text file uploaded.")
        filecontent = file.read().decode("utf-8")
    elif file.filename.endswith(".pdf"):
        print("PDF file uploaded.")
        filecontent=pdf_to_txt(file)
    else:
        print("Unsupported file type.")
    return {"document_id": "123"}   


@app.route("/summary", methods=["POST"])
def summary():
    global filecontent
    return {"summary": gemini_response(filecontent)}


@app.route("/ask", methods=["POST"])
def ask():
    global question
    # global chromadb_result
    question = request.json.get("question")
    print("--------------------------------------------------")
    print("Question received:", question)
    chromadb_result = chromadb_response(filecontent, question)
    print("--------------------------------------------------")
    print("ChromaDB result:", chromadb_result)
    result = gemini_answer_to_quetions(chromadb_result)
    print("--------------------------------------------------")
    print("Gemini answer:", result)
    accuracy = test_accuracy(question, result, run_test(question))
    print("--------------------------------------------------")
    print("Your accuracy for the question:", accuracy)
    print("--------------------------------------------------")
    return {"answer": result}






app.run(debug=False, use_reloader=False, host='0.0.0.0', port=5000,)
