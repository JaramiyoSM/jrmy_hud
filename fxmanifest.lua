fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'jrmy_hud'
author 'Jaramiyo'
version '1.1.1'
description 'Cute cacao + rose HUD by Jaramiyo (status, money, info, vehicle)'

shared_scripts {
    'config.lua',
    'locales/*.lua',
}

client_scripts {
    'shared/bridge.lua',
    'client/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/fonts/*.ttf',
}
