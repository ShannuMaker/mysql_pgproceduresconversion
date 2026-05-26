# body_extractor.py
import re

def extract_body(ddl: str) -> str:
    """
    Extract the main procedure body between the first BEGIN and the final END; that ends the body.
    This is more robust than a plain uppercase find because it uses regex word boundaries.
    """
    # find first 'BEGIN' (word)
    m_begin = re.search(r'\bBEGIN\b', ddl, flags=re.I)
    if not m_begin:
        return ""

    # try to find the last occurrence of 'END;' (case-insensitive)
    ddl_upper = ddl.upper()
    end_idx = ddl_upper.rfind('END;')
    if end_idx == -1:
        # fallback: find last 'END' (not perfect but better than nothing)
        end_idx = ddl_upper.rfind('END')
        if end_idx == -1:
            end_idx = len(ddl)

    # Return everything between the end of the first BEGIN token and just before the final END;
    return ddl[m_begin.end():end_idx].strip()


def extract_declares(body):

    pattern = r"DECLARE\s+(?!CONTINUE HANDLER)(?!EXIT HANDLER)(.*?);"

    matches = re.findall(pattern, body, flags=re.I | re.S)

    declares = []

    for m in matches:
        declares.append(m.strip())

    body = re.sub(r"DECLARE\s+(?!CONTINUE HANDLER)(?!EXIT HANDLER).*?;", "", body, flags=re.I | re.S)

    return declares, body


def extract_exceptions(body: str):
    """
    Extract EXCEPTION ... WHEN ... blocks (PL/pgSQL style) from the body.
    Returns (body_without_exceptions, exception_block_string or empty string).
    """
    matches = list(re.finditer(r'(?is)(EXCEPTION\b.*?)(?=\nEND;|\Z)', body))
    if not matches:
        return body, ""

    exception_blocks = []
    spans = []
    for m in matches:
        start = m.start(1)
        # try to find the following 'END;' that terminates the block
        # find index of '\nEND;' after start
        idx_end = body.upper().find('\nEND;', start)
        if idx_end == -1:
            end = len(body)
        else:
            end = idx_end
        spans.append((start, end))

    # extract blocks and build new body skipping spans
    new_body_parts = []
    last = 0
    for s, e in spans:
        exception_blocks.append(body[s:e].strip())
        new_body_parts.append(body[last:s])
        last = e
    new_body_parts.append(body[last:])

    new_body = ''.join(new_body_parts).strip()
    exception_block = "\n\n".join(exception_blocks).strip()

    return new_body, exception_block
