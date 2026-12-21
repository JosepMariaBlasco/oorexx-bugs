/* Windows: names with the device prefix, with backslashes and forward slashes */
do name over "\\.\pipe\mypipe", "//./pipe/mypipe", "\\.\COM10", "//./COM10", "nul", "\\.\nul", "//./nul"
  say left(name, 18) "qualify" left(qualify(name), 16) "exists ["stream(name, "c", "query exists")"]" -
    "read" try(name, "read") "write" try(name, "write")
end
exit
try: procedure
  use arg name, mode
  s = .stream~new(name)
  state = s~open(mode)
  if state == "READY:", mode == "write" then state = state "lineout" s~lineOut("x")
  s~close
  return state
