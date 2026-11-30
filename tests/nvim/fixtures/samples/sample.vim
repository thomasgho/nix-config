function! s:Greet(name) abort
  let l:msg = 'hello ' . a:name
  echo l:msg
endfunction

command! -nargs=1 Greet call s:Greet(<q-args>)
