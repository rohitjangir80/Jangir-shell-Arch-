.pragma library

var styles = [
    {name:"Iris", a:"#b8a1ff", b:"#76dedb", radius:23},
    {name:"Citrus", a:"#d2ed83", b:"#ffad65", radius:12},
    {name:"Petal", a:"#ffacc9", b:"#d8baff", radius:32},
    {name:"Blueprint", a:"#82baff", b:"#7ceaff", radius:6, rail:true},
    {name:"Sandstone", a:"#efc394", b:"#e1937b", radius:16, rail:true},
    {name:"Wallpaper", radius:21},
    {name:"Ember", a:"#eda59a", b:"#60d7c4", radius:20, rail:true},
    {name:"Classic", radius:21, rail:true}
]
function current(name) {
    return styles.find(s => s.name === name) || styles[0]
}
