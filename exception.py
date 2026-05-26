import re
def expection_handling(text,procedure_name):
    
    # Regex pattern to match the old handler block
    pattern = re.compile(r"""
        DECLARE\s+CONTINUE\s+HANDLER\s+FOR\s+NOT\s+FOUND  # start continue handler
        .*?                                               # anything (non-greedy)
        v_handler_invoked\s*:=\s*1\s*;                    # set flag
        .*?                                               # anything (non-greedy)
        DECLARE\s+EXIT\s+HANDLER\s+FOR\s+SQLEXCEPTION\s*,\s*SQLWARNING
        .*?                                               # anything (non-greedy)
        (?:GET\s+DIAGNOSTICS(?:\s+CONDITION\s+\d+)?\s*;.*?)?   # optional GET DIAGNOSTICS line(s)
        (?:@?\s*P2\s*=\s*MESSAGE_TEXT\s*;.*?)*            # optional @P2 = MESSAGE_TEXT; may be separate line
        INSERT\s+INTO\s+ErrorMsg\s*\(\s*StoredProcedureName\s*,\s*Error_Msg\s*\)
        \s*VALUES\s*\(\s*'([^']+)'\s*,\s*@?P2\s*\)\s*;     # capture procedure name (group 1)
        .*?                                               # anything (non-greedy)
        SELECT\s+sts\s*,\s*msg(?:\s*,\s*@?P2(?:\s+AS\s+\w+)?)?\s+FROM\s+StatusMessage\b.*?;
        .*?END\s*;                                        # closing END;
        """,
        flags=re.DOTALL | re.IGNORECASE | re.VERBOSE
    )

    # Replacement text with same variable name inside the new block
    def repl(match,procedure_name):
        proc_name = procedure_name
        print(proc_name)
        return f"""EXCEPTION

            WHEN NO_DATA_FOUND THEN
                p2 := 'No data found';
                Open cur for
                SELECT sts, msg FROM StatusMessage WHERE sm_id = 11;

            WHEN OTHERS THEN
                GET STACKED DIAGNOSTICS p2 = MESSAGE_TEXT;
                INSERT INTO ErrorMsg (StoredProcedureName, Error_Msg)
                VALUES ('{proc_name}', p2);

                Open cur for
                SELECT sts, msg, p2 AS ErrMsg
                FROM StatusMessage
                WHERE sm_id = 11;"""

    # Perform replacement

    
    new_text = pattern.sub(repl('',procedure_name), text)
    ifnull_command='IFNULL'
    
    text_updated = new_text.replace("IFNULL", "COALESCE")
    print("Replacement done!")

    # Write back updated file
    return text_updated


