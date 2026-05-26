def convert_handlers(body):

    body = re.sub(
    r"DECLARE\s+CONTINUE\s+HANDLER\s+FOR\s+NOT\s+FOUND",
    "EXCEPTION WHEN NO_DATA_FOUND THEN",
    body,
    flags=re.I
    )

    body = re.sub(
        r"DECLARE\s+EXIT\s+HANDLER\s+FOR\s+SQLEXCEPTION.*?",
        "EXCEPTION WHEN OTHERS THEN",
        body,
        flags=re.I | re.S
    )

    return body
