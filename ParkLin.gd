extends Control
## Original brush shapes. Rasterize each expression only once, even across saves.
const ART="""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 350" width="320" height="350">
<defs>
 <linearGradient id="shirt" x2="30%" y2="100%"><stop stop-color="#759870"/><stop offset="1" stop-color="#254d42"/></linearGradient>
 <linearGradient id="felt" x2="25%" y2="100%"><stop stop-color="#ffe6a1"/><stop offset="1" stop-color="#c79351"/></linearGradient>
 <linearGradient id="tan" x2="10%" y2="100%"><stop stop-color="#d98b57"/><stop offset=".42" stop-color="#ffcf94"/><stop offset="1" stop-color="#da8456"/></linearGradient>
 <linearGradient id="hair" x2="10%" y2="100%"><stop stop-color="#fff9e3"/><stop offset="1" stop-color="#b0bfb2"/></linearGradient>
</defs>
<g stroke="#293e32" stroke-width="5" stroke-linejoin="round" stroke-linecap="round">
<path fill="url(#shirt)" d="M18 341Q22 289 53 277L111 252H211L274 278Q302 291 304 341Z"/>
<path fill="#fcdd9e" d="M99 258L160 344L216 260Z"/>
<path fill="#ba7146" d="M117 215L116 273Q166 323 203 267L203 209Z"/>
<path fill="#9cb484" d="M112 243L82 265L104 311L132 292L158 336ZM208 243L241 267L215 308L190 291L162 336Z"/>
<path stroke="#492f22" stroke-width="20" d="M68 277L104 339M248 275L219 339"/>
<path stroke="#a5663b" stroke-width="11" d="M68 277L104 339M248 275L219 339"/>
<path fill="#ffc15c" d="M243 297L266 302L258 323L238 319Z"/>
<path stroke="#47674c" stroke-width="3" fill="none" d="M245 315Q243 303 258 305Q256 318 245 315L253 309"/>
<path fill="#976047" d="M75 137Q18 132 43 190Q55 210 79 204M249 131Q300 126 279 180Q267 205 238 198"/>
<path fill="#efaa71" stroke="none" d="M67 149Q32 130 44 173Q49 188 64 190M251 145Q286 122 275 166L257 183"/>
<path fill="url(#hair)" d="M65 172Q35 129 65 85Q104 29 214 65Q278 76 259 163L244 157L215 210L95 207Z"/>
<path fill="url(#tan)" d="M67 126Q67 75 147 75Q239 61 249 120L244 185Q234 261 166 265Q89 269 71 196Z"/>
<path fill="#894b32" opacity=".38" stroke="none" d="M68 137Q173 100 249 127L243 98L68 105Z"/>
<path fill="url(#hair)" d="M61 130Q64 179 82 180L92 203Q151 236 225 196L239 157L251 143L245 202L251 211L237 210Q231 236 206 253L208 260L183 258Q160 279 125 261L115 264L110 253Q79 239 76 217L64 218L70 204Q55 186 61 130Z"/>
<path stroke="#9ba79b" stroke-width="4" fill="none" d="M87 213Q96 236 117 241M229 205Q223 228 207 237M132 250L145 255"/>
<ellipse cx="100" cy="178" rx="23" ry="13" fill="#e9805d" stroke="none"/><ellipse cx="221" cy="172" rx="22" ry="13" fill="#e9805d" stroke="none"/>
<path fill="none" stroke="#ad6045" stroke-width="3" d="M77 156L86 159M80 167L88 165M233 152L242 149M233 158L241 160"/>
<g id="brows" fill="#fff6dc" stroke="#684122" stroke-width="3"><path d="M83 136Q88 115 126 117Q146 121 130 130Q107 126 83 136Z"/><path d="M185 118Q213 103 234 129Q210 123 191 129Q175 129 185 118Z"/></g>
<g id="eyes" fill="#372b24" stroke="none"><ellipse cx="115" cy="155" rx="8" ry="11"/><ellipse cx="204" cy="151" rx="8" ry="11"/><circle fill="white" cx="117" cy="151" r="3"/><circle fill="white" cx="206" cy="147" r="3"/></g>
<g fill="none" stroke="#3b4237" stroke-width="5"><circle cx="114" cy="156" r="30"/><circle cx="205" cy="152" r="30"/><path d="M144 151Q159 141 175 150M83 151L63 141M235 146L251 134"/></g>
<path fill="none" stroke="#fffae6" stroke-width="4" d="M94 151L104 139M186 147L196 135"/>
<path id="mouth" fill="#663328" stroke="#663328" d="M134 207Q160 233 188 204Q159 249 134 207Z"/>
<path fill="url(#hair)" stroke="#83583b" stroke-width="3" d="M160 184Q137 176 120 193L99 207Q114 219 134 212L127 220Q155 218 162 202Q178 218 197 214L191 209Q209 214 221 202Q201 199 193 189Q180 178 160 184Z"/>
<path fill="#e68c5e" stroke="#a35335" stroke-width="3" d="M152 156Q151 168 140 175Q134 193 161 194Q189 192 181 173Q170 170 169 159"/>
<path fill="none" stroke="#ffdb9d" stroke-width="6" d="M148 178Q148 173 156 173"/>
<g transform="rotate(-4 158 89)">
<path fill="#85512e" d="M9 102Q10 67 159 71Q302 67 311 103Q297 133 247 121L223 103H85L67 123Q19 126 9 102Z"/>
<path fill="url(#felt)" d="M63 91L82 31Q88 15 124 15L174 24L214 18Q232 19 237 45L254 95Z"/>
<path fill="#b17b3c" stroke="none" d="M93 30L141 37L179 32L153 48L115 45Z"/>
<path fill="#446a52" d="M72 62Q159 81 244 59L253 91H64Z"/>
<path fill="#f3c366" d="M10 99Q54 78 149 84Q255 77 309 100Q317 116 292 113Q178 96 31 115Q3 115 10 99Z"/>
<path stroke="#fff1ba" fill="none" stroke-width="4" d="M30 102Q87 86 160 91"/>
<path fill="#8cba68" d="M211 84Q205 51 232 35Q246 69 211 84Z"/>
<path fill="#b1cd7f" d="M215 80Q239 52 264 59Q251 82 215 80Z"/>
<path fill="none" stroke-width="3" d="M212 81L228 51M217 79L250 66"/>
</g></g></svg>
"""
static var faces:Dictionary={}
var mood:="calm"
var blink_in:=3.1
var nod:=0.

func _init():
	mouse_filter=MOUSE_FILTER_IGNORE
	custom_minimum_size=Vector2(54,58)
	size_flags_vertical=SIZE_SHRINK_CENTER

func react(value:String):
	if value==mood:return
	mood=value
	nod=.45
	queue_redraw()

func _process(dt:float):
	if not is_visible_in_tree():return
	var closed:=blink_in<=.13
	blink_in-=dt
	if blink_in<=0.:blink_in=4.3
	if nod>0. or closed!=(blink_in<=.13):queue_redraw()
	nod=maxf(0.,nod-dt)

func _draw():
	var expression:="blink" if blink_in<=.13 else mood
	if not faces.has(expression):
		var svg:=ART
		if expression in ["joy","blink"]:
			var a:=svg.find('<g id="eyes"')
			var b:=svg.find('</g>',a)+4
			var lines:='M103 155Q115 141 126 154M193 151Q204 137 215 150' if expression=="joy" else 'M103 155Q115 162 126 154M193 151Q204 158 215 150'
			svg=svg.left(a)+'<path d="'+lines+'" fill="none" stroke="#402a23" stroke-width="6"/>'+svg.substr(b)
		if expression=="concern":
			svg=svg.replace("M134 207Q160 233 188 204Q159 249 134 207Z","M144 225Q160 214 178 224Q161 222 144 225Z").replace('id="brows"','id="brows" transform="translate(0,-9)"')
		if expression=="joy":svg=svg.replace("159 249","159 268")
		var img:=Image.new()
		if img.load_svg_from_string(svg)!=OK:return
		faces[expression]=ImageTexture.create_from_image(img)
	var w:=minf(size.x,size.y*320./350.)
	var y:=sin(nod*PI/.45)*w*.046
	var c:=size*.5
	draw_circle(c,w*.49,Color("ffd996"))
	draw_circle(c,w*.465,Color("627951") if mood!="concern" else Color("af694a"))
	draw_texture_rect(faces[expression],Rect2(c-Vector2(w*.5,w*.535-y),Vector2(w,w*1.094)),false)
