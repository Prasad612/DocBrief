
import os

from google import genai

client = genai.Client()

def run_test(test_question):
	with open("testsuite/tiger_test.txt", "r", encoding="utf-8") as file:
		for line in file:
			if test_question.lower() in line.lower():  
				# print(line.strip())  # .strip() removes trailing newline characters
				test_answer = next(file, "")
				print("--------------------------------------------------")
				print("Test case answer:", test_answer)
				return test_answer 

def test_accuracy(question, answer, test_answer):
    try:
        print("--------------------------------------------------")
        print("Checking Accuracy")
        response = client.models.generate_content(
            model='gemini-3.8-flash',
            contents=f'compare both answers and give simple accuracy if answers are matched, AI Answer: {answer}\n'
                     f' Test case answer:\n{test_answer}',
        )
        accuracy=response.text
        return accuracy
    except Exception as e:
        return f"Error: {str(e)}"