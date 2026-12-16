-- File Explorer (Nemo)
if (get_application_name() == "Nemo") then
    set_window_geometry(200, 100, 1100, 750)
end

-- System Settings
if (get_application_name() == "Cinnamon-settings") then
    set_window_geometry(250, 120, 1000, 700)
end

-- Software Manager (Mintinstall)
if (get_application_name() == "Mintinstall") then
    set_window_geometry(150, 80, 1200, 800)
end

-- Console / Terminal (Gnome-terminal)
if (get_application_name() == "Gnome-terminal") then
    set_window_geometry(300, 200, 1000, 600)
end
