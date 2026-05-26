import re

def extract_parameters(ddl):

    match = re.search(r"CREATE\s+PROCEDURE\s+\w+\s*\(", ddl, re.I)

    if not match:
        return []

    start = match.end()
    depth = 1
    i = start

    while i < len(ddl):

        if ddl[i] == "(":
            depth += 1

        elif ddl[i] == ")":
            depth -= 1

            if depth == 0:
                break

        i += 1

    params = ddl[start:i]

    return [p.strip().replace("IN ", "") for p in params.split(",") if p.strip()]
