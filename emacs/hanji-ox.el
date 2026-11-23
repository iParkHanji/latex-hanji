;;; hanji-ox.el --- Org export classes for the Hanji LaTeX suite  -*- lexical-binding: t; -*-

;; Copyright (c) 2026 Kay Park
;; SPDX-License-Identifier: MIT

;;; Commentary:

;; Adds two `org-latex-classes' entries and a batch export helper.
;;
;;   #+latex_class: hanji-article          ; A4 article
;;   #+latex_class: hanji-beamer           ; 16:9 slides (export with ox-beamer)
;;
;; Mode: `#+latex_class_options: [dark]' for the article,
;; `#+beamer_theme: hanji [dark]' for slides, or the MODE argument below.
;; Special blocks map to the Hanji environments: #+begin_prompt,
;; #+begin_finding, #+begin_userturn, #+begin_comparison, ... and
;; `#+attr_latex: :options [label]' gives the optional label.

;;; Code:

(require 'ox-latex)
(require 'ox-beamer)

(defconst hanji-ox--sections
  '(("\\section{%s}" . "\\section*{%s}")
    ("\\subsection{%s}" . "\\subsection*{%s}")
    ("\\subsubsection{%s}" . "\\subsubsection*{%s}")))

(defun hanji-ox--class (name header)
  "Return an `org-latex-classes' entry NAME with HEADER."
  (append (list name (concat header "\n[NO-DEFAULT-PACKAGES]\n[NO-PACKAGES]"))
          hanji-ox--sections))

;; \HanjiMode lets a build script choose the mode without editing the file.
(dolist (entry
         (list (hanji-ox--class
                "hanji-article"
                "\\providecommand\\HanjiMode{light}\n\\documentclass[\\HanjiMode]{hanji-article}")
               (hanji-ox--class
                "hanji-beamer"
                "\\providecommand\\HanjiMode{light}\n\\documentclass[presentation,aspectratio=169]{beamer}")))
  (setq org-latex-classes (cons entry (assoc-delete-all (car entry) org-latex-classes))))

;; Tool calls and results are verbatim environments: pass the block's Org
;; source through untouched instead of exporting (and escaping) it.
;; #+attr_latex: :options [← EXIT 2] becomes the badge of a toolresult.
(defun hanji-ox--special-block (orig block contents info)
  "Export toolcall/toolresult BLOCK verbatim; others via ORIG with CONTENTS, INFO."
  (let ((type (downcase (org-element-property :type block))))
    (if (not (member type '("toolcall" "toolresult")))
        (funcall orig block contents info)
      (let* ((opts (org-export-read-attribute :attr_latex block :options))
             (badge (and opts (string-match "\\`\\[\\(.*\\)\\]\\'" opts)
                         (match-string 1 opts)))
             (raw (string-trim-right
                   (org-element-interpret-data (org-element-contents block)))))
        (format "\\begin{%s}%s\n%s\n\\end{%s}"
                type
                (if (and badge (equal type "toolresult"))
                    (if (string-prefix-p "badge=" badge)
                        (format "[%s]" badge)
                      (format "[badge={%s}]" badge))
                  "")
                raw type)))))
(advice-add 'org-latex-special-block :around #'hanji-ox--special-block)

(defun hanji-ox-export (file &optional beamer mode outdir)
  "Export Org FILE to LaTeX with the Hanji classes; return the .tex path.
With BEAMER non-nil, export slides with ox-beamer and the hanji theme.
MODE is \"light\", \"dark\" or \"print\" (default: whatever the file says,
else light). OUTDIR is where the .tex goes (default: next to FILE)."
  (let* ((file (expand-file-name file))
         (outdir (file-name-as-directory (expand-file-name (or outdir (file-name-directory file)))))
         (tex (concat outdir (file-name-base file) ".tex"))
         (org-export-with-toc nil)
         ;; Article tables may break across pages; slides keep tabular.
         (org-latex-default-table-environment (if beamer "tabular" "longtable"))
         ;; foo_bar stays literal (commands, file names); use _{x} for subscripts.
         (org-export-with-sub-superscripts '{})
         ;; #+subtitle goes to the class's \subtitle, not glued onto the title.
         (org-latex-subtitle-separate t)
         (org-latex-subtitle-format "\\subtitle{%s}")
         (org-latex-default-class (if beamer "hanji-beamer" "hanji-article"))
         (org-beamer-theme "hanji [\\HanjiMode]")
         ;; Tool turns are verbatim, which Beamer allows only in fragile frames.
         (org-beamer-frame-default-options "fragile")
         (org-latex-hyperref-template
          "\\hypersetup{pdfauthor={%a}, pdftitle={%t}, pdfcreator={%c}}\n")
         (org-latex-src-block-backend
          (if (and (require 'engrave-faces nil t)
                   (assq (if (equal mode "dark") 'hanji-dark 'hanji-light)
                         (bound-and-true-p engrave-faces-themes)))
              'engraved 'verbatim))
         (org-latex-engraved-theme (if (equal mode "dark") 'hanji-dark 'hanji-light)))
    (make-directory outdir t)
    (with-current-buffer (find-file-noselect file)
      (unwind-protect
          (progn
            (org-export-to-file (if beamer 'beamer 'latex) tex)
            (when mode
              ;; Fix the mode inside the .tex as well, for builds that do not
              ;; predefine \HanjiMode.
              (with-temp-file tex
                (insert-file-contents tex)
                (goto-char (point-min))
                (when (re-search-forward "^\\\\providecommand\\\\HanjiMode{[a-z]+}" nil t)
                  (replace-match (format "\\\\providecommand\\\\HanjiMode{%s}" mode) t)))))
        (kill-buffer)))
    tex))

(provide 'hanji-ox)
;;; hanji-ox.el ends here
