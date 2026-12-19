extends SceneTree
func _init():
 var count=0
 for dir in ["fonts","art/ui","audio/sfx","audio/music"]:
  for file in DirAccess.get_files_at("res://assets/"+dir):
   if file not in ["NotoSansGujarati-Regular.ttf","NotoSansGujarati-Bold.ttf","avatar_aarav.png","avatar_kavya.png","rumal_daav_logo.png","btn_frame_gold.png","whistle_go.ogg","rumal_grab.ogg","grab_miss.ogg","tag_pop.ogg","escape_cheer.ogg","match_win.ogg","ui_click.ogg","playground_bgm.ogg"]:continue
   var item=load("res://assets/"+dir+"/"+file)
   assert(item!=null)
   if dir=="fonts":
    for c in "રૂમાલદાવખેલોપસંદગી":
     assert(item.has_char(c.unicode_at(0)))
   elif dir=="art/ui":
    assert(item.get_image().get_pixel(0,0).a<0.1)
    print(file,item.get_size())
   else:
    assert(item.loop==(dir=="audio/music"))
    print(file,item.get_length())
   count+=1
 assert(count==14)
 print("14/14 loaded")
 quit()
