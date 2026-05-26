import re

RULES = {
    "regex_replacements": [
        {"pattern": "IFNULL", "replace": "COALESCE"},
        {"pattern": r"\bELSE IF\b", "replace": "ELSIF"},
        {"pattern": r"SET\s+@([a-zA-Z0-9_]+)\s*=", "replace": r"\1 :="},
        {"pattern": r"@([a-zA-Z0-9_]+)", "replace": r"\1"}
    ],

    "remove_lines": [
        "SET SQL_SAFE_UPDATES"
    ]
}

def apply_rules(sql):

    for rule in RULES["regex_replacements"]:

        sql = re.sub(rule["pattern"], rule["replace"], sql, flags=re.I)

    cleaned = []

    for line in sql.split("\n"):

        skip = False

        for r in RULES["remove_lines"]:

            if r.lower() in line.lower():
                skip = True
                break

        if not skip:
            cleaned.append(line)

    return "\n".join(cleaned)
