from sqlglot import parse
from sqlglot.expressions import Select
import re



def detect_result_selects(body):

    pattern = r"^\s*SELECT\s+.*?;"

    matches = re.findall(pattern, body, flags=re.I | re.M)

    result = []

    for q in matches:

        uq = q.upper()

        if "INTO" in uq:
            continue

        if "COUNT(" in uq:
            continue

        if "JSON_TABLE" in uq:
            continue

        if "EXISTS" in uq:
            continue

        result.append(q)

    return result


def convert_to_refcursor(body):

    selects = detect_result_selects(body)

    cursor_params = []
    cursor_index = 1

    for query in selects:

        cursor = f"cur{cursor_index}"

        body = body.replace(
            query,
            f"OPEN {cursor} FOR {query}"
        )

        cursor_params.append(f"INOUT {cursor} REFCURSOR")

        cursor_index += 1

    return cursor_params, body
