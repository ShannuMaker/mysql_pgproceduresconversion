# parameter_extractor.py
import re

def _split_params_block(params_block: str):
    """Split a parameter block into individual parameters while ignoring commas inside
    parentheses or string literals."""
    parts = []
    cur = []
    depth = 0
    in_sq = False
    in_dq = False
    i = 0
    while i < len(params_block):
        ch = params_block[i]
        # toggle quote states (respect escapes by backslash)
        if ch == "'" and not in_dq:
            # check for escaped quote: previous char backslash
            if i == 0 or params_block[i-1] != '\\':
                in_sq = not in_sq
            cur.append(ch)
        elif ch == '"' and not in_sq:
            if i == 0 or params_block[i-1] != '\\':
                in_dq = not in_dq
            cur.append(ch)
        elif not in_sq and not in_dq:
            if ch == '(':
                depth += 1
                cur.append(ch)
            elif ch == ')':
                if depth > 0:
                    depth -= 1
                cur.append(ch)
            elif ch == ',' and depth == 0:
                part = ''.join(cur).strip()
                if part:
                    parts.append(part)
                cur = []
            else:
                cur.append(ch)
        else:
            cur.append(ch)
        i += 1

    last = ''.join(cur).strip()
    if last:
        parts.append(last)
    return parts

def extract_parameters(ddl: str):
    """
    Extracts procedure parameters from a CREATE PROCEDURE header.
    Returns a list of parameter strings like:
      ['P_AdminID VARCHAR(256)', 'P_SearchBy VARCHAR(256)', 'IN OUT cur REFCURSOR', ...]
    Preserves IN/OUT/INOUT and types.
    """
    # support quoted or unquoted procedure names, optional OR REPLACE
    m = re.search(r'CREATE\s+(?:OR\s+REPLACE\s+)?PROCEDURE\s+"?[A-Za-z0-9_]+"?\s*\(', ddl, flags=re.I)
    if not m:
        return []

    start = m.end()  # position after the opening '('
    depth = 1
    i = start
    while i < len(ddl):
        ch = ddl[i]
        if ch == '(':
            depth += 1
        elif ch == ')':
            depth -= 1
            if depth == 0:
                end = i
                break
        i += 1
    else:
        # no matching ')'
        return []

    params_block = ddl[start:end].strip()
    if not params_block:
        return []

    raw_params = _split_params_block(params_block)
    cleaned = []
    for p in raw_params:
        pp = p.strip()
        # normalize whitespace, collapse multiple spaces
        pp = re.sub(r'\s+', ' ', pp).strip()
        # normalize IN OUT / INOUT forms to "INOUT" or "IN"/"OUT"
        pp = re.sub(r'^\bIN\s+OUT\b', 'INOUT', pp, flags=re.I)
        # keep as-is otherwise (preserve direction tokens if present)
        cleaned.append(pp)
    return cleaned
