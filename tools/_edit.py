def sub(p,a,b,c=1):
    s=open(p,'rb').read().decode('utf-8'); crlf='\r\n' in s; s=s.replace('\r\n','\n')
    if '\n    var ' in s and '\n\tvar ' not in s: a=a.expandtabs(4); b=b.expandtabs(4)
    assert a in s,(p,a[:200]); s=s.replace(a,b,c)
    open(p,'wb').write((s.replace('\n','\r\n') if crlf else s).encode('utf-8'))
