import subprocess
import tempfile

SQLINES_PATH = r"C:\Users\Shanmukh\Downloads\sqlines-3.3.303\sqlines.exe"

def run_sqlines(sql_text):

    with tempfile.NamedTemporaryFile(delete=False, suffix=".sql") as f:
        f.write(sql_text.encode())
        input_file = f.name

    output_file = input_file + "_pg.sql"

    subprocess.run([
        SQLINES_PATH,
        "-s=mysql",
        "-t=postgresql",
        "-in=" + input_file,
        "-out=" + output_file,
        
    ])

    with open(output_file) as f:
        result = f.read()

    return result
