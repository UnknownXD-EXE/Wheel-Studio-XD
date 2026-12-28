.pragma library

// Keep stable preset IDs so saved 2.x themes retain their custom accent and media.
function make(name, accent, base, panel, raised, line, edge, sky, ridge, sun){
    return {name:name,accent:accent,base:base,panel:panel,raised:raised,line:line,
            edge:edge,sky:sky,ridge:ridge,sun:sun}
}
var themes = {
    dark: make("Alpine dusk","#54e9cf","#090f1a","#121d2d","#1c2a3e","#29394e","#354a64",
        ["#0a1630","#172e58","#3d5c97","#bb839c","#ffb68e"],["#544e76","#30385f","#1a2948","#111e35"],"#ffe8c4"),
    neon: make("Night race","#d7ff60","#0b0816","#191529","#29203f","#3c3153","#51406f",
        ["#0d0426","#2d1156","#8032aa","#ff5197","#ffb788"],["#582974","#3a175e","#231442","#12132e"],"#ffdd88"),
    glass: make("Glacier","#7dd9ff","#0b1726","#172c44","#243e5a","#34536d","#416784",
        ["#0a2138","#125477","#448fb3","#97dbe2","#c5fffa"],["#6287a3","#3a567d","#1a3250","#0e2039"],"#e6fbff"),
    minimal: make("Daylight","#165bbb","#e9eff6","#ffffff","#ecf2f8","#d3dfea","#bfd0e2",
        ["#2a517e","#4787c7","#9dcef5","#e1f1f9","#ffe2c7"],["#8099b1","#4e718f","#335470","#193451"],"#fffadb"),
    sunset: make("Sunset","#ffad6c","#1a1012","#2a1b1e","#40272a","#523333","#674445",
        ["#240f25","#53253c","#d56048","#f5af59","#ffdb78"],["#9f484b","#672e45","#391d33","#201425"],"#fff3b4"),
    forest: make("Evergreen","#9fe9ac","#091811","#10271f","#1d372e","#2a463d","#385e52",
        ["#071e29","#0d484c","#248276","#86ca8a","#f4dd8d"],["#356863","#22474a","#13343c","#0b242c"],"#efffcc"),
    redline: make("Redline","#ff737d","#120e13","#221b22","#352831","#48333e","#62404a",
        ["#140812","#3c152b","#ab3044","#ed5a5c","#ffae74"],["#772341","#4c1c33","#291525","#17101f"],"#ffcfbb"),
    graphite: make("Graphite","#d9e4f0","#0d1015","#1a1e24","#262c34","#343c48","#46515e",
        ["#10131c","#262c3d","#535e75","#9199b1","#cfd2de"],["#535868","#343b49","#262a33","#151923"],"#eff4ff")
}
function style(id) {return themes[id]||themes.dark}
