#!/usr/bin/env python3
"""Linux StatusNotifierItem helper for the native Godot game; no browser UI."""
import argparse,json,os,pathlib,signal,time,uuid
import dbus,dbus.service,dbus.mainloop.glib
import gi
gi.require_version('GdkPixbuf','2.0')
from gi.repository import GLib, GdkPixbuf
parser=argparse.ArgumentParser()
parser.add_argument('--data',required=True);parser.add_argument('--icon',required=True);parser.add_argument('--parent',type=int,required=True)
args=parser.parse_args();root=pathlib.Path(args.data);root.mkdir(parents=True,exist_ok=True)
SNI='org.kde.StatusNotifierItem';PROPS='org.freedesktop.DBus.Properties';MENU='com.canonical.dbusmenu'
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus=dbus.SessionBus();name='org.kde.StatusNotifierItem-%d-1'%os.getpid();owner=dbus.service.BusName(name,bus)
def write_private(path,value):
 temp=path.with_suffix('.tmp');fd=os.open(temp,os.O_WRONLY|os.O_CREAT|os.O_TRUNC,0o600)
 with os.fdopen(fd,'w') as f:json.dump(value,f)
 os.replace(temp,path)
def icon_pixmaps():
 result=[]
 for size in (16,24,32,48,64,128):
  pixbuf=GdkPixbuf.Pixbuf.new_from_file_at_scale(args.icon,size,size,True)
  pixels=pixbuf.get_pixels();stride=pixbuf.get_rowstride();channels=pixbuf.get_n_channels()
  packed=bytearray()
  for y in range(pixbuf.get_height()):
   for x in range(pixbuf.get_width()):
    offset=y*stride+x*channels
    packed.extend((pixels[offset+3] if channels==4 else 255,pixels[offset],pixels[offset+1],pixels[offset+2]))
  result.append(dbus.Struct((dbus.Int32(pixbuf.get_width()),dbus.Int32(pixbuf.get_height()),dbus.ByteArray(packed)),signature='iiay'))
 return dbus.Array(result,signature='(iiay)')
try:PIXMAPS=icon_pixmaps()
except Exception:PIXMAPS=dbus.Array([],signature='(iiay)')
def command(action):write_private(root/'tray-command.json',{'id':uuid.uuid4().hex,'action':action})
class Menu(dbus.service.Object):
 def __init__(self):super().__init__(owner,'/Menu')
 @dbus.service.method(MENU,in_signature='iias',out_signature='u(ia{sv}av)')
 def GetLayout(self,parent,depth,properties):
  children=[]
  for i,label in [(1,'Open Dot World'),(5,'Desktop widget'),(2,'Hide to tray'),(3,'Notification settings'),(4,'Quit Dot World')]:
   children.append(dbus.Struct((dbus.Int32(i),dbus.Dictionary({'label':label,'enabled':True,'visible':True},signature='sv'),dbus.Array([],signature='v')),signature='ia{sv}av'))
  return dbus.UInt32(1),dbus.Struct((dbus.Int32(0),dbus.Dictionary({'children-display':'submenu'},signature='sv'),dbus.Array(children,signature='v')),signature='ia{sv}av')
 @dbus.service.method(MENU,in_signature='ias',out_signature='a(ia{sv})')
 def GetGroupProperties(self,ids,names):return []
 @dbus.service.method(MENU,in_signature='isvu',out_signature='')
 def Event(self,item,event,data,timestamp):
  if event=='clicked':command({1:'show',5:'widget',2:'hide',3:'settings',4:'quit'}.get(int(item),'show'))
 @dbus.service.method(MENU,in_signature='a(isvu)',out_signature='ai')
 def EventGroup(self,events):
  for event in events:self.Event(*event)
  return []
 @dbus.service.method(MENU,in_signature='i',out_signature='b')
 def AboutToShow(self,item):return False
 @dbus.service.method(MENU,in_signature='ai',out_signature='aiai')
 def AboutToShowGroup(self,items):return [],[]
 @dbus.service.method(PROPS,in_signature='ss',out_signature='v')
 def Get(self,interface,key):return self.GetAll(interface)[key]
 @dbus.service.method(PROPS,in_signature='s',out_signature='a{sv}')
 def GetAll(self,interface):return {'Version':dbus.UInt32(3),'TextDirection':'ltr','Status':'normal','IconThemePath':dbus.Array([],signature='s')}
class Tray(dbus.service.Object):
 def __init__(self):super().__init__(owner,'/StatusNotifierItem')
 @dbus.service.method(PROPS,in_signature='ss',out_signature='v')
 def Get(self,interface,key):return self.GetAll(interface)[key]
 @dbus.service.method(PROPS,in_signature='s',out_signature='a{sv}')
 def GetAll(self,interface):
  return {'Category':'ApplicationStatus','Id':'dot-world','Title':'Dot World','Status':'Active','WindowId':dbus.UInt32(0),'IconName':'' if PIXMAPS else 'applications-games','IconPixmap':PIXMAPS,'IconThemePath':str(pathlib.Path(args.icon).resolve().parent),'OverlayIconName':'','OverlayIconPixmap':dbus.Array([],signature='(iiay)'),'AttentionIconName':'','AttentionIconPixmap':dbus.Array([],signature='(iiay)'),'AttentionMovieName':'','ToolTip':dbus.Struct(('',dbus.Array([],signature='(iiay)'),'Dot World','Your Dot’s little living space. Click to open.'),signature='sa(iiay)ss'),'ItemIsMenu':False,'Menu':dbus.ObjectPath('/Menu')}
 @dbus.service.method(SNI,in_signature='ii',out_signature='')
 def Activate(self,x,y):command('show')
 @dbus.service.method(SNI,in_signature='ii',out_signature='')
 def SecondaryActivate(self,x,y):command('show')
 @dbus.service.method(SNI,in_signature='ii',out_signature='')
 def ContextMenu(self,x,y):command('show')
 @dbus.service.method(SNI,in_signature='is',out_signature='')
 def Scroll(self,delta,orientation):pass
 @dbus.service.signal(SNI,signature='s')
 def NewStatus(self,status):pass
 @dbus.service.signal(SNI,signature='')
 def NewIcon(self):pass
menu=Menu();tray=Tray()
try:
 watcher=dbus.Interface(bus.get_object('org.kde.StatusNotifierWatcher','/StatusNotifierWatcher'),'org.kde.StatusNotifierWatcher')
 watcher.RegisterStatusNotifierItem(name)
 write_private(root/'tray-status.json',{'ready':True,'service':name,'pid':os.getpid(),'icon_pixmap_sizes':[int(item[0]) for item in PIXMAPS]})
except dbus.DBusException:
 write_private(root/'tray-status.json',{'ready':False,'error':'Desktop tray service unavailable.'})
 raise SystemExit(1)
GLib.idle_add(lambda: (tray.NewIcon(),tray.NewStatus('Active'),False)[-1])
loop=GLib.MainLoop()
def check_parent():
 try:os.kill(args.parent,0)
 except ProcessLookupError:loop.quit();return False
 return True
GLib.timeout_add_seconds(2,check_parent)
signal.signal(signal.SIGTERM,lambda *_:loop.quit())
try:loop.run()
finally:
 try:(root/'tray-status.json').unlink()
 except FileNotFoundError:pass
