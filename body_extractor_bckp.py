import re
def extract_body(ddl):

    ddl_upper = ddl.upper()

    start = ddl_upper.find("BEGIN")
    end = ddl_upper.rfind("END")

    if start == -1 or end == -1:
        return ""

    return ddl[start + 5:end]

def extract_declares(body):

    declares = re.findall(r"DECLARE\s+.*?;", body, flags=re.I)
    

    clean = []

    for d in declares:

        # remove DECLARE keyword
        d = re.sub(r"DECLARE\s+", "", d, flags=re.I)

        clean.append(d.strip())

        body = body.replace(d, "")

    return clean, body

def extract_exceptions(body):

    exception_pattern = r"(EXCEPTION\s+WHEN.*?)(?=SELECT|IF|UPDATE|INSERT|DELETE|END IF|$)"

    matches = re.findall(exception_pattern, body, flags=re.I | re.S)

    if not matches:
        return body, ""

    exception_block = "\n".join(matches)

    # remove from main body
    for m in matches:
        body = body.replace(m, "")

    return body.strip(), exception_block.strip()
