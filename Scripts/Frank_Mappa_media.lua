-- Local sample storage. The personal browser root lives outside the package.
return function(r)
 local sep=package.config:sub(1,1)
 local function browse(fallback)
  local root=r.GetExtState("FrankMappaSamples","MasterLibrary")
  local last=r.GetExtState("FrankMappaSamples","BrowseFolder")
  for _,p in ipairs({last,root,fallback}) do
   if p and p~="" then
    local dir=p:gsub("[/\\]+$","")..sep
    if r.EnumerateSubdirectories(dir,0) or r.EnumerateFiles(dir,0) then return dir end
   end
  end
  return fallback
 end
 local function folder(file)
  local parent=file and file:match("^(.*[/\\])")
  if parent then return parent.."Media"..sep.."Frank Mappa Samples"..sep end
 end
 local function same(a,b)
  if a==b then return true end
  local x,y=io.open(a,"rb"),io.open(b,"rb")
  local equal=false
  if x and y then
   repeat
    local u,e=x:read(262144)
    local v,f=y:read(262144)
    if e or f or u~=v then break end
    if not u then equal=true;break end
   until false
  end
  if x then x:close() end
  if y then y:close() end
  return equal
 end
 local function copy(file,src)
  local dir=folder(file)
  if not dir or src:sub(1,#dir)==dir then return src end
  local name=assert(src:match("([^/\\]+)$"))
  local stem,ext=name:match("^(.*)(%.[^.]*)$")
  if not stem or ext:lower()~=".wav" then return src end
  local dest=dir..name
  local count=1
  while r.file_exists(dest) do
   if same(src,dest) then return dest end
   count=count+1
   dest=dir..stem.." ("..count..")"..ext
  end
  local a=assert(io.open(src,"rb"))
  r.RecursiveCreateDirectory(dir,0)
  local temp=dest.."."..r.genGuid()..".part"
  local b,why=io.open(temp,"wb")
  if not b then a:close();error(why) end
  local ok,msg=pcall(function()
   while true do
    local data,err=a:read(262144)
    if err then error(err) end
    if not data then break end
    assert(b:write(data))
   end
   assert(b:flush())
  end)
  a:close()
  local closed=b:close()
  if not ok or not closed or not same(src,temp) or r.file_exists(dest) then
   os.remove(temp);error(msg or "Could not verify the project copy.")
  end
  local done,err=os.rename(temp,dest)
  if not done then os.remove(temp);error(err) end
  return dest
 end
 return {copy=copy,folder=folder,browse=browse}
end
