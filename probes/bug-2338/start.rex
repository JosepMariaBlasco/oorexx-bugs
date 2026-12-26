/* bug #2338: a program that starts, and then uses the services of rxapi */
say "started" .RexxInfo~version
parse source os .
signal on syntax name failed
step = "queued()"; say step queued()
step = "rxqueue create"; say step rxqueue("Create", "BUG2338")
step = "queue"; queue "x"; say step "done"
step = "pull"; parse pull line; say step line
step = "SysQueryMacro"; say step SysQueryMacro("NOSUCHMACRO")
say "end"
exit 0
failed:
  c = condition("O")
  say step "raised" c~code c~message
  say "end after an error"
  exit 5
