" **************************************************************************** "
"                                                                              "
"                                                         :::      ::::::::    "
"    .vimrc                                             :+:      :+:    :+:    "
"                                                     +:+ +:+         +:+      "
"    By: zcadinot <zcadinot@student.42.fr>          +#+  +:+       +#+         "
"                                                 +#+#+#+#+#+   +#+            "
"    Created: 2025/10/14 21:50:23 by zcadinot          #+#    #+#              "
"    Updated: 2025/10/14 21:50:28 by zcadinot         ###   ########.fr        "
"                                                                              "
" **************************************************************************** "

set nocompatible
filetype plugin indent on
syntax on
set mouse=a
set clipboard=unnamedplus
set termguicolors
set noshowmode
set encoding=UTF-8
set cmdheight=1
set laststatus=2
set tabstop=4
set shiftwidth=4
set expandtab

let g:user42 = 'zcadinot'
let g:mail42 = 'zcadinot@student.42.fr'

call plug#begin('~/.vim/plugged')

Plug 'morhetz/gruvbox'
Plug 'dracula/vim'
Plug 'bluz71/vim-moonfly-colors'
Plug 'flazz/vim-colorschemes'

Plug 'ryanoasis/vim-devicons'

Plug 'preservim/nerdtree'

Plug 'itchyny/lightline.vim'

Plug 'tpope/vim-surround'
Plug 'tpope/vim-commentary'
Plug 'tpope/vim-fugitive'
Plug 'preservim/nerdcommenter'

Plug 'sheerun/vim-polyglot'


Plug 'easymotion/vim-easymotion'
Plug 'mhinz/vim-startify'
Plug 'Zibgame/Vim-C_compiler'
Plug '42Paris/42header'

Plug 'vim-scripts/DoxygenToolkit.vim'


call plug#end()

let g:lightline = {
      \ 'colorscheme': 'dracula',
      \ 'active': {
      \   'left': [ [ 'mode', 'paste' ],
      \             [ 'gitbranch', 'filename', 'modified' ] ]
      \ },
      \ 'component_expand': {
      \   'gitbranch': 'fugitive#head'
      \ }
      \ }

set laststatus=2

colorscheme dracula

let mapleader = " "

inoremap jk <Esc>
inoremap kj <Esc>

nnoremap <C-n> :NERDTreeToggle<CR>

nnoremap <C-s> :w<CR>
inoremap <C-s> <Esc>:w<CR>a

nnoremap <C-z> :u<CR>
inoremap <C-z> <Esc>:u<CR>a

nmap <Leader>f <Plug>(easymotion-bd-f)

let g:startify_custom_header = [
      \ '░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░ ▒▓██████████████▓▒░  ',
      \ '░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░ ▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░ ',
      \ ' ░▒▓█▓▒▒▓█▓▒░░░▒▓█▓▒░ ▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░ ',
      \ ' ░▒▓█▓▒▒▓█▓▒░░░▒▓█▓▒░ ▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░ ',
      \ '  ░▒▓█▓▓█▓▒░  ░▒▓█▓▒░ ▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░ ',
      \ '  ░▒▓█▓▓█▓▒░  ░▒▓█▓▒░ ▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░ ',
      \ '   ░▒▓██▓▒░   ░▒▓█▓▒░ ▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░  ',
      \ '  ',
      \ '      [p] Plugins       [n] NERDTree'
      \ ]

let g:startify_lists = [
      \ { 'type': 'files',     'header': ['   Mes fichiers récents']       },
      \ { 'type': 'bookmarks', 'header': ['   Mes favoris']               },
      \ { 'type': 'sessions',  'header': ['   Mes sessions sauvegardées']},
      \ ]

let g:startify_custom = [
      \ { 'type': 'commands', 'header': ['   Raccourcis Utiles'], 'content': [
      \     {'c': 'NERDTreeToggle', 'd': 'Ouvrir / fermer NERDTree'},
      \     {'c': 'PlugStatus', 'd': 'Voir l’état des plugins'},
      \     {'c': 'CocList extensions', 'd': 'Lister extensions Coc'}
      \ ]}
      \ ]

nnoremap <leader>m :call StartifyMenu()<CR>
nnoremap <leader>p :PlugStatus<CR>
nnoremap <leader>n :NERDTreeToggle<CR>

augroup startify_mappings
  autocmd!
  autocmd FileType startify call StartifyMappings()
augroup END

function! StartifyMappings()
  nnoremap <buffer> p :PlugStatus<CR>
  nnoremap <buffer> n :NERDTreeToggle<CR>
endfunction

function! CheckBackspace() abort
  let col = col('.') - 1
  return !col || getline('.')[col - 1] =~# '\s'
endfunction

set t_Co=256
set termguicolors

augroup TransparentBackground
  autocmd!
  autocmd ColorScheme * highlight Normal     ctermbg=NONE guibg=NONE
  autocmd ColorScheme * highlight NormalNC   ctermbg=NONE guibg=NONE
  autocmd ColorScheme * highlight SignColumn ctermbg=NONE guibg=NONE
  autocmd ColorScheme * highlight LineNr     ctermbg=NONE guibg=NONE
  autocmd ColorScheme * highlight Folded     ctermbg=NONE guibg=NONE
augroup END

highlight Normal     ctermbg=NONE guibg=NONE
highlight NormalNC   ctermbg=NONE guibg=NONE
highlight SignColumn ctermbg=NONE guibg=NONE
highlight LineNr     ctermbg=NONE guibg=NONE
highlight Folded     ctermbg=NONE guibg=NONE



let g:syntastic_c_checkers = ['norminette', 'gcc']
let g:syntastic_aggregate_errors = 1

let g:syntastic_c_norminette_exec = 'norminette'
let g:syntastic_c_norminette_args = '-R CheckTopCommentHeader'

let g:c_syntax_for_h = 1
let g:syntastic_c_include_dirs = [
      \ 'include', '../include', '../../include',
      \ 'libft', '../libft/include', '../../libft/include'
      \ ]

let g:syntastic_check_on_open = 1
let g:syntastic_check_on_wq = 0

let g:syntastic_always_populate_loc_list = 1
let g:syntastic_auto_loc_list = 0

let g:syntastic_enable_balloons = 0
let g:syntastic_echo_current_error = 0

let g:syntastic_enable_signs = 1
let g:syntastic_error_symbol = '✗'
let g:syntastic_warning_symbol = '✗'
