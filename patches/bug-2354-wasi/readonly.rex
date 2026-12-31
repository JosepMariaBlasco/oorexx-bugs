/* Bug #2354: the methods still answer on WebAssembly, where they work by name */
name = "f2354.txt"
call SysFileDelete name
call lineout name, "line"; call lineout name
f = .File~new(name)
f~setReadOnly; say "setReadOnly: canWrite" f~canWrite
f~setWritable; say "setWritable: canWrite" f~canWrite
.File~new("nowhere")~setReadOnly; .File~new("nowhere")~setWritable; say "missing file: no error"
call SysFileDelete name
