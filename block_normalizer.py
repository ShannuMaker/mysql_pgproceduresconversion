import re

def normalize_blocks(body):

    # remove MySQL transaction commands
    body = re.sub(r"\bSTART\s+TRANSACTION\b\s*;", "", body, flags=re.I)
    body = re.sub(r"\bCOMMIT\b\s*;", "", body, flags=re.I)
    body = re.sub(r"\bROLLBACK\b\s*;", "", body, flags=re.I)

    body = re.sub(
    r'(IF\s+.*?\s+THEN)\s*BEGIN',
    r'\1',
    body,
    flags=re.I
    )

    body = re.sub(
        r'(ELSE)\s*BEGIN',
        r'\1',
        body,
        flags=re.I
    )

    body = re.sub(r'END\s*;', '', body)

    body = re.sub(r'\bBEGIN\b', '', body)
    body = re.sub(r'\bEND\s*;', '', body)

    body = re.sub(r"END IF\b", "END IF;", body)

    return body
