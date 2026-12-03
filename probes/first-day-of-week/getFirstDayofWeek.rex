say fetchLocalefirstDayOfWeek()

::routine fetchLocalefirstDayOfWeek                                     private

   parse upper source os .

   if os = 'WINDOWSNT'
   then do
   -- Windows locale first day of week is stored (0 indexed) in registry
   -- at HKEY_CURRENT_USER\Control Panel\International\iFirstDayOfWeek
      if   \.WindowsRegistry~isA(.Class)
      then .context~package~loadPackage('winsystm.cls')

      reg = .WindowsRegistry~new
      key = reg~open(reg~current_user, 'Control Panel\International', 'READ')
      if key \= 0 then do
      -- val is a stem with entries "DATA" and "TYPE"
         val = reg~getValue(key, 'iFirstDayOfWeek')
         reg~close(key)
         if val \== .nil, val['DATA']~datatype('W')
         then win_day = val['DATA']
         if win_day >= 0, win_day <=6
         then RETURN win_day + 1        -- Windows 0 indexes this    -->|
      end

      RAISE syntax 93.900 array ('Unable to determine first day of week from Windows registry')
   end
   else do
      out = .array~new
      if os = 'DARWIN'  -- MacOS
      then cmd = 'osascript -l JavaScript -e "ObjC.import(''Foundation''); $.NSCalendar.currentCalendar.firstWeekday"'
      else cmd = 'locale first_weekday'

      address system cmd with output using (out)

      if rc = 0, out~items > 0
      then do
         wkDay1 = out[1]~strip
         -- POSIX & MacOS locale first_weekday: 1=Sun, 2=Mon, ..., 7=Sat
         if wkDay1~datatype('W'), wkDay1 >= 1, wkDay1 <= 7
         then do
            if wkDay1 = 1 then return 7
            return wkDay1 - 1
         end
      end

      RAISE syntax 93.900 array ('Unable to determine first day of week from' os 'locale')

   end

