::  u2do: your todo.txt, kept on your ship
::
::    The state is the todo.txt file itself, kept byte for byte, plus
::    the page's settings (sort, hide done, filters) as a separate
::    piece of text.  There is no other model of the tasks to drift.
::
::    web (only for you, logged in):
::      GET       /apps/u2do               the page (site/index.html)
::      GET       /apps/u2do/todo.txt      the file, exactly as stored (export)
::      PUT/POST  /apps/u2do/todo.txt      replace the file (import, save)
::      GET/PUT   /apps/u2do/settings      the page's settings (json text)
::
::    dojo:
::      .^(wain %gx /=u2do=/todo/txt)           read it, one cord per line
::      :u2do &txt ~['(A) Call Mom @phone']     replace it
::
/+  default-agent, dbug, server
|%
+$  versioned-state  $%(state-0 state-1)
+$  state-0  [%0 text=@t]
+$  state-1  [%1 file=octs settings=@t]
+$  card  card:agent:gall
::
++  give
  |=  [eyre-id=@ta sp=simple-payload:http]
  ^-  (list card)
  (give-simple-payload:app:server eyre-id sp)
::
++  reply
  |=  [type=@t body=octs]
  ^-  simple-payload:http
  :_  `body
  :-  200
  :~  ['content-type' type]
      ['cache-control' 'no-store']
  ==
::
++  page
  |=  =bowl:gall
  ^-  simple-payload:http
  =/  pax=path
    /(scot %p our.bowl)/[q.byk.bowl]/(scot %da now.bowl)/site/index/html
  (reply 'text/html; charset=utf-8' (as-octs:mimes:html .^(@t %cx pax)))
::
++  got-body
  |=  req=inbound-request:eyre
  ^-  octs
  ?~(body.request.req [0 0] u.body.request.req)
--
::
%-  agent:dbug
=|  state-1
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
::
++  on-init
  ^-  (quip card _this)
  :_  this
  [%pass /eyre/connect %arvo %e %connect [~ /apps/u2do] dap.bowl]~
::
++  on-save  !>(state)
++  on-load
  |=  old-vase=vase
  ^-  (quip card _this)
  =/  old  !<(versioned-state old-vase)
  ?-  -.old
    %1  `this(state old)
    %0  `this(state [%1 (as-octs:mimes:html text.old) ''])
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?+    mark  (on-poke:def mark vase)
  ::  replace the whole file from the dojo
  ::
      %txt
    ?>  =(src.bowl our.bowl)
    =/  ls=wain  !<(wain vase)
    =/  new=@t  (rap 3 (turn ls |=(l=@t (cat 3 l '\0a'))))
    `this(file (as-octs:mimes:html new))
  ::
      %handle-http-request
    =/  [eyre-id=@ta req=inbound-request:eyre]
      !<([@ta inbound-request:eyre] vase)
    ::  anyone but you, logged in, is sent to the login page
    ::
    ?.  &(authenticated.req =(src.bowl our.bowl))
      [(give eyre-id (login-redirect:gen:server request.req)) this]
    =/  rl=request-line:server  (parse-request-line:server url.request.req)
    =/  meth  method.request.req
    =/  put=?  ?=(?(%'PUT' %'POST') meth)
    ?:  ?=([[%apps %u2do %todo ~] [~ %txt]] [site.rl ext.rl])
      ?:  ?=(%'GET' meth)
        [(give eyre-id (reply 'text/plain; charset=utf-8' file)) this]
      ?.  put  [(give eyre-id [[405 ~] ~]) this]
      =/  new=octs  (got-body req)
      [(give eyre-id (reply 'text/plain; charset=utf-8' new)) this(file new)]
    ?:  ?=([[%apps %u2do %settings ~] ~] [site.rl ext.rl])
      ?:  ?=(%'GET' meth)
        =/  s=@t  ?:(=('' settings) '{}' settings)
        [(give eyre-id (reply 'application/json' (as-octs:mimes:html s))) this]
      ?.  put  [(give eyre-id [[405 ~] ~]) this]
      =/  new=@t  q:(got-body req)
      [(give eyre-id (reply 'application/json' (got-body req))) this(settings new)]
    ::  anything else is the page
    ::
    ?.  ?=(%'GET' meth)
      [(give eyre-id [[405 ~] ~]) this]
    [(give eyre-id (page bowl)) this]
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+  path  (on-peek:def path)
    [%x %todo ~]  ``txt+!>((to-wain:format q.file))
  ==
::
::  the only subscriptions are eyre's, to send web responses
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?+  path  (on-watch:def path)
    [%http-response *]  `this
  ==
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?+  wire  (on-arvo:def wire sign-arvo)
    [%eyre %connect ~]  `this
  ==
::
++  on-leave  on-leave:def
++  on-agent  on-agent:def
++  on-fail   on-fail:def
--
