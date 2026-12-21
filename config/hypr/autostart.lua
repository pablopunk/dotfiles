-- Extra autostart processes.
-- o.launch_on_start("my-service")
o.launch_on_start("hyprsunset")
-- Keep Ardia alive with a hidden parked window so HYPER+G is fast from zero.
o.launch_on_start(os.getenv("HOME") .. "/.bin/ardia-park")
