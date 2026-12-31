# What's new in Grimorio

What changes in each version, from newest to oldest.

This file is the English version of `NOVEDADES.md`, with the same sections.
Grimorio ships it inside and shows it when you open a new version after
updating (and in Settings → about → «what's new»). Each version is a
`## X.Y.Z` section; what goes under it is plain Markdown.

## 1.0.4

- **Canvases arrange themselves.** «Arrange» (or O) turns the pieces into a mosaic with
  no gaps. Shift+O packs them without resizing. Double-click one to see it up close.
- **Videos and GIFs play inside a canvas**, muted and in a loop. P pauses them. Up to
  four videos play at once; click another one to give it a turn.
- **Float a whole canvas.** It stays on top of your other windows while you work, and
  follows the changes you make in Grimorio.
- **Grayscale and mirror on a canvas,** with G and H. The original doesn't change.
- **Flip images and videos horizontally** with Shift+H or from the menu. Like rotating,
  Grimorio remembers it, you can undo it and the file is not touched.
- **The editor rotates and flips videos.** What you see is what you get: trim it, rotate
  it, and the new file comes out that way for any other program.
- **Arrow keys go on to the next video.** ← and → still move through the video, and at
  either end one more press goes to the previous or next one. Page Up and Page Down
  always do.
- **Fixes.** The selected piece of a canvas no longer turns black when you zoom in a lot.
- If you use the same library on several computers, update them all: older versions show
  flipped items unflipped, and lose the flip, grayscale and mirror when they save.

## 1.0.3

- **Two tags show items with either one.** Before, only items with both came up, and
  nothing said so. The tags menu now shows «or» and «and» between tags: click one to
  switch it. Clicking tags in the details panel works the same way.
- **Advanced filters.** The new «advanced» button combines conditions on tags, type,
  text, stars, date, size and more, in «and» and «or» groups, one inside another. The
  library updates as you edit, and you can save the result as a smart folder.
- **Several types at once.** Pick images and videos without the menu closing, or leave
  a type out. Right-clicking a type or a tag in its menu leaves it out.
- **Parentheses in the search box** do the same by hand:
  `(#food type:video | stars:5)`.
- **Tagging many items shows its progress.** With a lot selected, the tag spins while it
  is being added and then says how many of them have it. Suggestions come sooner too,
  and the ones they all have go away.
- If you use the same library on several computers, update them all before saving smart
  folders with groups: older versions don't understand them.

## 1.0.2

- **Saving videos from X works again.** X changed its site: the «to Grimorio»
  button disappeared and videos failed with «X answered 403». The extension now
  finds the video in the page you are looking at.
- After updating, reload the extension in your browser's extensions page (↻) and
  then the X tabs you have open.

## 1.0.1

- **Markers in videos.** Press K to leave a marker on the timeline with a name
  already filled in: press Enter to keep it, or type another. Shift+← and Shift+→
  jump from one to the next. They are saved with the video, and search finds their
  names. Sounds have them too.
- **Adjust the cutout.** On an image without background you change how much stays,
  the edge, the margin and the halo, and see it at once. Paint what is missing or
  left over: the brush follows contours and stops at the edges.
- **Removing a background shows its work.** A light goes over the image while it
  runs, and pressing it twice no longer makes two copies.
- **You can tell what is transparent**, with a checkerboard behind it in the viewer
  and in the grid. T switches to white, black, a contrasting color or nothing.
- **Accept only what you want from the AI.** Each name, note and tag has its own
  switch, and you can fix it on the spot. It can also look at one image again.
- **«Similar» no longer goes through your whole library.** It looks at the closest
  ones first and shows them as it finds them. «Look at more» keeps going.
- **Canvases are an add-on.** If you already used Grimorio they stay on.
- **Glass video controls** in the crystal theme: they float over the picture and let
  it show through.
- **Skipping in a video shows how far you went** on the timeline, and it adds up if
  you press several times.
- **Loop points come off the way they go on:** press I or O again, or right-click
  the letter.
- **Ollama answers.** Some models, such as `qwen3-vl:8b`, think until they run out of
  room. Grimorio now says so and suggests `qwen3-vl:8b-instruct`, which works.
- **Fixes.** The editor plays at your volume, and you can change it right there. F is full screen again in the viewer. Making a version the main one no
  longer leaves the viewer blank. Phone photos keep their orientation when their
  background is removed. The storage bar stays inside its panel.

## 1.0.0

Grimorio reaches 1.0. Your library opens as always, with nothing to convert.

- **Canvases.** An endless table to lay out your images and write notes next to
  them. Pick a few, right-click → «take to a canvas…». A canvas points to your
  items without copying them and shows up in the grid like one more file;
  double-click to open it. With «add» you search your library and drag onto the
  table without leaving.
- **Add-ons.** In Settings → add-ons you turn on only what you use, and what is
  off does not show up in any menu:
  - **Similar**: pick an image and see the ones you have that look
    like it. It works on your computer.
  - **Search outside**: museums, Wikimedia Commons, Poly Haven, Openverse and
    Freesound. What you save comes in with its author, licence and page.
  - **Name and tag**: a recipe says what to look at and what to fill in. Try it
    with three, go over what it suggests, remove what you don't like and apply.
    Ctrl+Z undoes all of it.
  - **Inspire me**: suggests three directions for your references, each with a
    palette. What it finds sits on the canvas until you decide.
  - **How it was made**: takes the prompt out of images made with ComfyUI,
    Stable Diffusion, InvokeAI or NovelAI and puts it in the note.
- **The AI comes turned off.** You turn it on and choose: Ollama, on your
  computer, or Claude with your own key. With Claude, the images you pick are
  sent to Anthropic and billed to your account.
- **File with the keyboard.** With something selected, press F, type a few
  letters of the folder and Enter. Shift+D repeats the last folder.
- **Livelier folders.** Give them an emoji, a drawing or an image of
  yours as an icon, search and filter them in
  the sidebar, and set tags that whatever goes in gets on its own.
- **Several references on top.** Pick a few and Ctrl+T floats them all, spread
  across the screen. Esc closes one and Shift+Esc closes all.
- **iPhone photos and more formats.** HEIC, AVIF, JPEG XL and SVG are shown and
  edited like the rest. HEIC, AVIF and JPEG XL need ffmpeg.
- **A better Eagle import.** It copes with odd entries without leaving anything
  behind, tells you what it can't bring and keeps folder icons and tags.
- **Thumbnail size with a slider**, next to the views.
- **Faster animations**, and at your pace. In Settings you can make them slower or
  turn them off.
- **When you create a library** it asks for its name and where to keep it.
- Right-clicking no longer stutters, the settings have room on both sides and
  the fixed views in the sidebar stay still.
- **New icon.** The same open book, simpler, with a golden page turning.
- **Tell us.** In Settings → about you can send an idea or a bug.

## 0.1.34

- **The arrows drive the video.** With a video or a sound open in the viewer,
  left and right move 5 seconds back or forward, and up and down change the
  volume. Ctrl+left and Ctrl+right go to the previous or next item. In photos
  nothing changes: the arrows still go from one to the next.

## 0.1.33

- **Bring your Eagle library.** In the library menu, «import an Eagle
  library…» brings the files with their folders, tags, stars, notes, dates and
  the website each one came from. Your Eagle library is not touched, and
  importing again only adds what is missing.
- **Keep a reference in sight.** «Float on top» (Ctrl+T) opens what you picked in
  a small window that stays above the others, to draw, animate or model next to
  it. It works with images, GIFs, video, sound, PDF, 3D models and fonts. The
  wheel changes its size and Ctrl+wheel its transparency; in videos, Space
  pauses and «,» and «.» go frame by frame.
- **Connect Claude, Codex or another assistant.** With `grim mcp` it can search
  your library, look at the images, tag them and sort them into folders. It
  can't delete anything, and it doesn't see what you marked as adult. The README
  says how to set it up.
- **An interface that steps aside.** The top and bottom bars tuck themselves
  away and leave the screen to your images; move the mouse near the top and that
  bar comes back. The fixed views in the sidebar are now a row of icons.
- **Change the keyboard shortcuts.** In Settings → shortcuts, click one and press
  the new key. F11 makes the window full screen.
- **A calmer viewer.** It has a button to leave, a single click no longer skips
  to the next photo, and photos and videos change without jumps or black gaps.
- **Videos in the grid start muted** when you rest the mouse on them. If you want
  sound, turn it on in Settings.
- **Liquid glass menus and selectors.** Menus flow out of their button like a
  drop and stay joined to it, and a lens slides to whatever you pick, in the
  settings index too.
- **A cleaner list.** In narrow windows it drops columns instead of covering the
  names, and videos no longer start playing in the middle of a row.

## 0.1.32

- **The glass theme, out of the box.** New installs start with it when the
  computer runs it well: Grimorio measures that on first launch and picks a
  lighter version if it is a close call. If you already use another theme
  nothing changes; you are offered a try once, and one click brings yours back.
  Turn the effect off in Settings → general → «liquid glass».
- **Changing colors now also changes the selection, the buttons and the video
  controls**, which used to stay blue. Text on the glass bars is readable over
  any picture.
- **Drag the A and B points on the video timeline.** The video follows. Drag
  one up and release to remove it.
- **Better video controls.** A speaker that shows how loud it is, a play button
  that keeps its size, and no icon over the picture when paused.
- **A cleaner search box.** Filters set with the buttons are no longer written
  in it; the funnel inside shows them when you want. The trash always opens
  without filters.
- **Panels fold sooner** as you narrow them, and while dragging you see how the
  grid would end up.
- **Menus and dialogs close with a transition**, the way they open.

## 0.1.31

- **A borderless grid.** Cells now sit edge to edge with square corners, like
  a mosaic: more image, less background. If you prefer the old spacing, pick
  normal, thin or none in Settings → grid → «spacing».

## 0.1.30

- **The top bar fits narrow windows.** The item count and the search box no
  longer slide under the title. When space runs short, the bar tucks things
  away: the search box narrows, the views move to Ctrl+L and, if needed, the
  search becomes a magnifier that opens when clicked or with Ctrl+F.

## 0.1.29

- **A new theme, glass.** Panels float like glass over a colored light: what
  lies behind them bends at their edge and is frosted in the middle. The grid
  scrolls under the top bar, the detail panel takes on the color of what you
  select, and you pick the background light in Settings → general (violet,
  ocean, forest, amber, pink, graphite or none). It comes with its own
  typeface, Inter.
- **Everything responds to your touch.** Cells, buttons and rows sink a little
  when pressed and bounce back; menus and windows grow in. In the glass theme,
  filter menus sprout from their button and the view marker stretches like a
  droplet when you switch.
- **Switching to the list no longer stalls.** Moving to the list view froze
  the window for over a second; now it's instant.
- **A guided tour.** The first time you open Grimorio, a few steps show you
  each part of the window. Take it again whenever you like from Settings →
  general.
- **Selecting feels lighter.** Shift+click, Ctrl+click and dragging no longer
  slow the window down in libraries full of videos and sounds.
- **The list really sorts.** Clicking a column changed the name and the
  thumbnail, but type, dimensions, size and date stayed as before. Every
  column now sorts, and a second click reverses the order.
- **The wheel speeds up.** Keep turning it in the same direction and the grid
  goes faster and faster, up to eight times, with a marker on the right
  showing where you are. A single notch still moves a little, for fine
  control.
- **Friendlier panels.** Dragging a panel's edge shows where it will end up,
  and the grid rearranges when you let go. Drag it all the way to the side and
  the panel collapses. The left sidebar can now collapse too, with Ctrl+B.
- **You choose whether the panel autoplays.** A new setting makes the video or
  sound you select wait for you to press play. And collapsing the panel no
  longer resumes what you had paused.
- **Referenced folders feel alive.** While a big folder is being read, the
  bottom bar moves, shows a percentage, and what comes in appears in the grid
  as it goes. Unreferencing it sends its items to the trash and removes its
  folders; your files on disk are not touched.
- **The trash explains what it deletes.** Before moving something to the
  trash you're told what happens to your files, with a box to stop seeing it.
  And the delete-forever warnings say what is lost and what isn't.
- **Video editing .blend files make sense.** A Blender video editing project
  says it has nothing 3D and offers to open it in Blender, instead of staying
  on «opening with Blender…».

## 0.1.28

- **3D models show up on Linux with NVIDIA.** On Wayland with an NVIDIA card,
  the 3D viewer stayed empty for every model. They now show and rotate like
  everywhere else.
- **Double-click a web page to go to the website.** It opens the original
  page in your browser. If Grimorio doesn't know where it came from, it opens
  the saved copy, which works offline. Enter still opens the viewer with the
  screenshot.
- **The source is readable and clickable.** The details panel shows the site
  and the page each thing came from («huggingface.co/…/model»), not just the
  site. Click it to open it.

## 0.1.27

- **Pinterest in the extension.** Hover over a pin and «to Grimorio» shows
  up, and right click saves the same thing. From a photo you get the
  original upload, larger than what Pinterest shows; from a video, the full
  mp4.
- **Always know where it came from.** Anything saved from Pinterest keeps the
  pin link as its source, so you can credit it if you use it.
- To get it, press ↻ on the Grimorio card in your browser's extensions page
  (Settings → browser reminds you).

## 0.1.26

- **Reference a folder without copying it.** In the library menu → «linked
  folders», click «reference a folder from disk…». Grimorio reads it where it
  is, subfolders included, and takes no extra space. The folder on disk is
  never touched, not even when you delete things in Grimorio.
- **Your notes follow the file.** Referenced files take notes, tags and stars
  like anything else. Move or rename a file on disk and it keeps all of that.
- **In step with the disk.** What you add shows up on its own, what you edit
  gets updated and what you delete goes to Grimorio's trash. If it comes back,
  it leaves the trash by itself. A disconnected drive loses nothing.
- Linking a folder still copies whatever new shows up in it into the
  library, as before.

## 0.1.25

- **The browser extension on Windows.** «connect», in Settings → browser, now
  works on Windows with Chrome, Edge, Brave, Vivaldi and Chromium. Until now
  it only did on Linux. If it gives you trouble, tell us on GitHub.
- **Pick images from a page.** Click the extension button → «Pick images»
  (`Alt+Shift+I`) and every large image on the page shows up in a grid.
  Select the ones you want, with Shift for a range, and save them in one go.
- **More from the extension button.** Save the whole page (`Alt+Shift+S`) or a
  screenshot of what you see, with a light or dark look to match your
  browser. If Grimorio isn't connected, it shows the steps.
- **The button over photos, optional.** You can turn off the one that shows up
  on Instagram, TikTok, X and 4chan. Right click keeps working.

If you already use the extension, press ↻ on its card in
`chrome://extensions` to get the new version.

## 0.1.24

- **Right-click a smart folder.** Right-click a smart folder in the sidebar
  to rename or delete it, the same as with folders. Double-clicking its name
  still renames it, and deleting it never touches what's inside.
- **Renaming a folder from its menu works again.** Choosing «rename» after
  right-clicking a folder showed an empty box and didn't save the new name.
  Now the box comes with the current name, ready to edit.
- **The tag list closes when you click elsewhere.** The suggestions under the
  search box stayed open until you pressed Esc. Now they close as soon as you
  click anywhere else, and that click still does what you meant, like
  selecting an item. Click the search box to bring them back.

## 0.1.23

- **The browser extension, where you can find it.** Settings has a new
  «browser» page with the steps to install the extension, each one a click
  away (connect, copy the extensions address, copy the folder), and it tells
  you whether it's connected. If it falls behind after you update Grimorio,
  it reminds you to reload it.
- **A tip at the right moment.** The first time you paste or drop something
  from a website, Grimorio tells you the extension does it in one click. It
  shows once; «no, thanks» and it's gone.
- **Copy where a file lives.** Right-click anything and choose «copy the
  path» (Ctrl+Shift+C) to copy its full location on disk as text, ready to
  paste into a terminal, another program's «open» box or a document. With
  several selected you get one path per line. On Windows it comes with
  backslashes (`C:\…`). Anything that came from a website also offers
  «copy the web address», the page it came from.

## 0.1.22

- **Save whole web pages to read offline.** Paste a page address into
  Grimorio (Ctrl+V) or drop a link on the window, and it keeps the whole page
  in a single `.html` file, with its styles, images and fonts inside, so it
  still opens when you are offline or the site changes. Before, it only kept
  the page's preview image. Sites built entirely with JavaScript can come out
  incomplete this way; for those, right-click the page in your browser and
  choose «Save to Grimorio»: the browser extension keeps the page as you see
  it. Web pages are a new type, with their own «web pages» filter
  (`type:web`) and the page's preview image (or a screenshot, from the
  extension) as thumbnail. From the viewer, the right-click menu or the
  details panel you can «read the saved copy» in your browser or «open the
  original website».
- **Save photos and videos from X.** The browser extension now shows the
  «to Grimorio» button on X (Twitter) too, and right click saves what is under
  the mouse: photos at their original size and videos at the largest quality
  X offers. Update the browser extension to get both.
- **Volume control in the details panel.** Videos playing in the panel on the
  right now have a volume bar next to the mute button: drag it, click it or
  use the mouse wheel over it.
- **Volume that sounds right.** The volume bar now follows how the ear
  hears: each step sounds like the same change, from loud to quiet. Before,
  most of the bar barely changed anything and all the change was in the last
  quarter.
- **Volume is remembered.** The volume you choose is the same in the panel
  and in the viewer, and stays after closing Grimorio. Before, it went back
  to the maximum every time.
- **Filter and exclude tags with clicks.** The filter row has a new «tags»
  button: search for a tag and press ✓ to show only items with it, or ⊘ to
  hide them. You can combine several. Right-clicking a tag in the details
  panel also lets you filter by it or exclude it. It writes `#tag` and
  `-#tag` in the search box, so you can still type them by hand.
- **Items without a preview show their own name.** After importing
  something new, a file without a thumbnail could show the name of the one
  that was in its place before.

## 0.1.21

- **Sound follows the system output with Qt 6.10 too.** On distributions with
  Qt 6.10 or newer, videos could play through a different output (for
  example, a Bluetooth speaker) instead of the headphones chosen on the
  desktop, and switching outputs didn't move them. Now they follow the
  system output again.

## 0.1.20

- **Grimorio no longer freezes when left open.** When the system switched
  sound output (for example, Bluetooth headphones that turn themselves off
  after a while) with a video open or paused, the window froze and had to be
  force closed. That no longer happens.
- **A video that is already playing always switches output.** If headphones
  turned off and back on while a video was open, that video kept playing
  through them even after you chose the speakers. Now it moves to the output
  you choose.

## 0.1.19

- **Sound follows the system output.** If you switch from speakers to
  headphones (or back) while Grimorio is open, videos play through the new
  output, including the ones you open afterwards. Before, they stayed on
  whichever output was active when Grimorio started. The same goes for
  connecting or removing Bluetooth headphones.

## 0.1.18

- **Settings, redone.** The settings panel (Ctrl+,) is no longer one long
  list: it has five pages (general, grid, stacks and editor, updates and
  about), each with its title and a line saying what it is for. Settings
  are grouped in boxes, switches respond on the whole row, and pick-one
  options (theme, language, stacks, snapping) are a selector with a marker
  that slides to the chosen one. In the paper theme nothing feels cramped
  anymore.
- **Scrolling inside settings** no longer moves the grid behind it when you
  reach the end of a page.

## 0.1.17

- **Grimorio in English.** In Settings → appearance → language you choose
  español, English or the system default (if your system is in Spanish, it
  stays in Spanish). It applies the next time you open Grimorio. It covers
  everything: menus, notices, what Ctrl+Z undoes, the what's new panel and
  the browser extension, which follows the browser's language.
- **The search box understands both languages.** `type:video` and
  `tipo:vídeo`, `stars:>=4` and `estrellas:>=4`, `date:today` and
  `fecha:hoy`. Filter buttons write in the interface language, and a smart
  folder saved in one language keeps working in the other. Batch renaming
  also accepts `{name}` and `{date}`.
- **Video colors, right when playing.** On Linux, pressing play changed the
  colors of some videos: reds turned orange and skin looked yellowish, even
  though the thumbnail looked fine. It was a bug in the Qt that ships with
  Ubuntu, with HD videos (almost all of them: OBS, YouTube, phones). Now
  they play with the same colors as the thumbnail.
- **Shorter buttons in the inspector**, so they are no longer cut off.

## 0.1.16

- **More room to look.** In the viewer, the photo or video is no longer
  covered by the playback bar or by the versions in its stack. And with H, or
  the eye button, the whole interface disappears and what you are looking at
  fills the entire window without going full screen. The interface comes back
  when you move the mouse and hides again when you leave it still. H or Esc
  bring it back.
- **Buttons in the viewer.** At the top right you have edit, remove background
  (on photos), save frame (on videos), item only and full screen.
- **Right click in the viewer.** It opens the menu for what you are looking at
  instead of closing the viewer. Esc and double click still close it.
- **Delete removes the version you are viewing.** With a stack open in the
  viewer, Delete sends the version you see large to the trash, leaving the
  rest of the stack alone. Ctrl+Z brings it back.
- **Save a frame.** In a video, «save frame» (or S) saves what is on screen as
  an image in your library, in the same folders and with the same tags as the
  video.
- **A more comfortable video editor.** It opens with the whole video
  selected. The handles at the ends are bigger and show their time, and the
  section can be dragged as a whole without changing its length. Snapping
  sticks the start and end to round times, every half second (you can change
  it in Settings, «editor»). The cut is saved as a version or as a new video,
  and before saving you can see whether it will be instant or needs
  re-encoding.
- **Dragging a video's scrub bar** pauses it while you drag and starts it
  again when you let go.
- **Fixed:** when the editor was opened a second time with the same video, the
  section got stuck on a single frame, looping.

## 0.1.15

- **Fixed:** if you changed your computer's sound output (from headphones to
  speakers, for example) with Grimorio open, videos and sounds kept playing
  through the old one. Now they follow whichever one you choose.

## 0.1.14

- **Long videos without stutters.** When you opened a long video, preparing
  the scrub bar preview kept the whole computer busy for a few seconds (longer
  the longer the video), right while you were clicking on the bar. Now it is
  about thirty times lighter. And clicking or dragging the bar quickly no
  longer piles up jumps.
- **Fixed:** after opening something with Enter and closing it with Esc, the
  arrow keys stopped moving around the grid.

## 0.1.13

- **Trim videos and sounds.** With a video or a sound selected, press E (or
  right click, «open in editor»): mark the in and out points over the frames
  or the waveform, with I and O, and save. The section is saved as a version
  in its stack, without touching the original, and instantly: there is no
  re-encoding, so it takes the same time with an hour-long video. «Exact»
  re-encodes to cut on the precise frame.
- **Leave things out in the search bar.** A minus sign in front removes
  whatever matches it: `#food -#spicy`, `-tipo:video`, `-draft`. And a bar
  accepts either of two: `#food|dessert`.
- **Smart folders you can edit.** The + creates the folder right away, even
  if it is empty, and whatever you filter while it is open becomes its
  filters. «Save as folder» names it after its filters («food · not spicy»);
  double click to change it.
- **Suggested tags.** Below the tags of the selected item you get
  suggestions: from its name, from images that look like it, from tags that
  usually go with the ones it already has and from its folder. Also new ones
  (in italics), taken from the file name or from the folder it came from. One
  click and it is added.
- **3D models with their textures.** GLB, glTF, .blend and .fbx show their
  colors and textures in the grid and in the viewer. The ones you already had
  get updated with `grim miniaturas` (with Grimorio closed).
- **Touch-ups in the right click menu.** Rotate, create version, remove
  background and the editor, all together.
- **Fixed:** when you picked a tag in the search bar and clicked the cross,
  the filter was removed but the text stayed there.

## 0.1.12

- **A video's versions, in sight.** In the viewer, with a video that has
  stacked versions, the row for choosing a version was hidden by the video
  itself. Now it always sits on top, and so does the rating, in full screen
  too.

## 0.1.11

- **Two libraries at once.** In the library menu, each one has a button to
  open it in a new window (or Ctrl + click), and there is «open another in a
  new window…». The one you had open stays.
- **Copy from one library to another by dragging.** Drag from the grid of one
  window to the grid of another library: it is copied with its name, tags,
  rating, note, source and rotation. The original library keeps everything.
- **Scrolling with the wheel, without sliding.** Each notch moves the same
  amount and the grid stops where it should; with a touchpad it follows your
  finger.
- **Duplicate videos in a stack.** The viewer shows their versions for videos
  too, and plays the one you choose. V goes to the next version and Shift + V
  to the previous one, with photos too.
- **Sort by «oldest»**, with the first things that came in at the top.
- **Fixed:** in linked folders, what you sent to the trash could come back in
  on its own. And if an import from a linked folder failed, that folder
  stopped bringing things in until a restart.

## 0.1.10

- **Rotate photos and videos.** In the viewer, R rotates right and Shift + R
  left, or use their buttons. It stays rotated in the grid, the inspector and
  the viewer, and Ctrl + Z undoes it. The file is not touched.
- **Full screen video.** F, double click or its button. When the mouse is
  still, the controls move out of the way and only the video remains.
- **Zoom into a video without stopping it.** The wheel zooms in until you can
  see the pixels, as with photos; Z resets it. Jumps with Shift + arrow are now
  10 seconds.
- **Interface size from the keyboard.** Ctrl + «+» and Ctrl + «−», like in a
  browser; Ctrl + 0 sets it back to 100 %. Thumbnail size moves to Ctrl +
  wheel.
- **The video in the inspector, muted.** It has its own sound button and a
  setting to always play with sound. Space pauses and resumes it, and double
  click opens it large.
- **Buttons show their shortcut** when you hover over them.
- **Dragging an image into another app** works even when Grimorio fills the
  whole screen.
- **Fixed:** with the viewer open, Delete left the viewer empty and the arrow
  keys went back to the start. Now it moves on to the next one.

## 0.1.9

- **Reorder with Shift.** To move an image to a different spot in the library,
  drag it while holding Shift. A plain drag no longer moves the grid, so
  dragging an image out to another app is easier. Shift + click still selects
  a range.

## 0.1.8

- **Fixed:** a video could play twice at the same time. It happened when you
  selected it and opened it large with a double click: it kept playing
  underneath too.

## 0.1.7

- **Delete forever.** In the trash, Delete or the button removes what you
  choose from the disk, after asking. Before, they put it back in the library.
- **Restore.** In the trash, the button on the card restores the image.
- **Enter confirms** questions, such as «empty trash».
- **Fixed:** importing right after another import could say «another process
  is writing» when there was none.

## 0.1.6

- **Versions of an image.** The same image at several file sizes is stacked,
  and the grid shows just one. When you open it you choose which one to see.
- **Lighter versions.** Right click, «create version…». In JPEG, PNG or WebP,
  and you see how much it will weigh before creating it. The original is not
  touched.
- **Remove background.** Right click, «remove background». It runs on your
  computer and is kept as another version of the image.
- **Duplicate images.** If you import one you already had at another size,
  Grimorio offers to stack them.
- **Updating on Linux brings everything.** If you are coming from 0.1.5,
  Grimorio finishes installing itself the first time you open it.

## 0.1.5

- **Linked folders, as nodes.** The library menu opens a new view: your
  library on the left, with the disk folder where it lives, and each linked
  folder on the right, joined by a line along which whatever comes in flows.
  When something new arrives, its line pulses. From there you connect a new
  folder (the «+» node) or disconnect one (its ×); what already came in
  stays. A folder that is not there, such as one on a disconnected drive,
  looks dimmed and starts working again by itself when it comes back.
- **«Link» instead of «watch».** It does the same as before (whatever appears
  in that folder comes into the library by itself), with a name that says
  better what it does. In the tree, a linked folder has a chain link icon;
  clicking it opens the node view.
- **Rename the library.** «Rename this library…» in the menu under its name.
  It changes the name you see and leaves the folder on disk as it is, so
  nothing that points to it breaks.
- **What's new after updating.** When you open a new version for the first
  time, Grimorio shows exactly this. To see it again: Settings → about →
  «what's new».
- **A clearer portable version for Windows.** When you open the zip you only
  see `Grimorio.exe`, a `LEEME.txt` and the `programa` folder, instead of two
  hundred loose files.

## 0.1.4

- **Update from inside the app.** «Update now» downloads the new version,
  checks that it is exactly the published one and installs it; Grimorio
  closes and opens again by itself, with your library. On Windows with the
  installer, and on Linux if the program folder belongs to you; otherwise it
  opens the downloads page.
- **A new version notice you can actually see.** A colored pill in the bottom
  bar, a dot on the gear and a card at the very top of Settings.
- **Settings, at the top left.** The gear is now next to the library name,
  and a bit bigger.

## 0.1.3

- **A missing library no longer leaves you without a window.** If the library
  being opened cannot be found (a drive that is not mounted, a folder that was
  moved), Grimorio opens the last one you used, or creates one in Documents,
  and tells you which one it could not find. Before, it closed without saying
  anything.

## 0.1.2

- Settings in the «about» panel.

## 0.1.1

- **New version notice.** Once a day Grimorio asks its website which is the
  latest version, without sending anything of yours, and tells you if there
  is a new one. You can turn it off in Settings.

## 0.1.0

- The first published version: a visual library for Linux and Windows with
  images, video, sound, PDF and 3D models in a folder of your own; tags,
  folders, smart folders, search by text, color and date, and a viewer for
  each kind of file.
