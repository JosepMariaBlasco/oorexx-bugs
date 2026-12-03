say fetchLocalefirstDayOfWeek()

::routine fetchLocalefirstDayOfWeek private

   parse upper source os .

   Select case (os)
      when 'WINDOWSNT'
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
      when 'DARWIN' -- MacOS
         then do
            out = .array~new
            address system 'osascript -l JavaScript -e "ObjC.import(''Foundation''); $.NSCalendar.currentCalendar.firstWeekday"' with output using (out)
            if rc = 0, out~items > 0
            then do
               macDay = out[1]~strip
            -- Cocoa NSCalendar firstWeekday: 1=Sun, 2=Mon, 3=Tue, ..., 7=Sat
               if macDay~datatype('W'), macDay >= 1, macDay <= 7
               then do
                  if macDay = 1 then return 7
                  return macDay - 1
               end
            end

            RAISE syntax 93.900 array ('Unable to determine first day of week from macOS locale')

         end /* DO */
         -- UNIX, LINUX, FREEBSD, NETBSD, DRAGONFLY, SUNOS, AIX, HP-UX, HAIKU, CYGWIN
      otherwise
            out = .array~new
            address system 'locale first_weekday' with output using (out)
            if rc = 0, out~items > 0
            then do
               posixDay = out[1]~strip
               -- POSIX locale first_weekday: 1=Sun, 2=Mon, 3=Tue, ..., 7=Sat
               if posixDay~datatype('W'), posixDay >= 1, posixDay <= 7
               then do
                  if posixDay = 1 then return 7
                  return posixDay - 1
               end
            end

            RAISE syntax 93.900 array ('Unable to determine first day of week from Linux locale')

   end /* select */

