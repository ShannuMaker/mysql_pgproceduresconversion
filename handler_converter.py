import re

def convert_handlers(body):

    exception_sql = ""

    # NOT FOUND handler
    pattern1 = r"DECLARE\s+CONTINUE\s+HANDLER\s+FOR\s+NOT\s+FOUND\s+BEGIN(.*?)END"
    match = re.search(pattern1, body, flags=re.I | re.S)

    if match:
        handler_body = match.group(1).strip()

        body = re.sub(pattern1, "", body, flags=re.I | re.S)

        body = f"""
IF NOT FOUND THEN
{handler_body}
END IF;

""" + body


    # SQLEXCEPTION / SQLWARNING handler
    pattern2 = r"DECLARE\s+EXIT\s+HANDLER\s+FOR\s+(SQLEXCEPTION|SQLWARNING|SQLEXCEPTION,SQLWARNING).*?BEGIN(.*?)END"
    match = re.search(pattern2, body, flags=re.I | re.S)

    if match:
        handler_body = match.group(2).strip()

        exception_sql = f"""
-- converted MySQL handlers
{handler_body}
"""

        body = re.sub(pattern2, "", body, flags=re.I | re.S)

    return body, exception_sql
