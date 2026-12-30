;;; build-site.el --- Publish the website with org-publish  -*- lexical-binding: t; -*-

;; Run with: emacs -Q --script build-site.el   (see build.sh)

;;; Packages — installed into the repo so `emacs -Q' builds are reproducible

(require 'package)
(setq package-user-dir (expand-file-name ".packages")
      ;; `package-initialize' loads ~/.emacs.d/package-quickstart.el when it
      ;; exists (even under -Q), activating your personal packages instead of
      ;; ours.  Point it at a file inside the repo's package dir instead.
      package-quickstart-file (expand-file-name "package-quickstart.el"
                                                package-user-dir)
      package-archives '(("gnu"   . "https://elpa.gnu.org/packages/")
                         ("melpa" . "https://melpa.org/packages/")))
(package-initialize)
(dolist (pkg '(htmlize))
  (unless (package-installed-p pkg)
    (unless package-archive-contents (package-refresh-contents))
    (package-install pkg)))

(require 'ox-publish)

;;; Global HTML export settings

(setq org-html-validation-link nil
      org-html-doctype "html5"
      org-html-html5-fancy t
      org-html-head-include-default-style nil
      org-html-head-include-scripts nil
      org-html-htmlize-output-type 'css
      org-html-head (concat
                     "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
                     "<link rel=\"stylesheet\" href=\"/css/style.css\">")
      org-publish-timestamp-directory (expand-file-name ".cache/")
      make-backup-files nil)

;;; Shared fragments

(defvar my/nav
  (concat "<div class=\"site-title\"><a href=\"/\">Hypostatic Link</a></div>"
          "<nav class=\"site-nav\">"
          "<a href=\"/\">Home</a>"
          "<a href=\"/journal/\">Journal</a>"
          "<a href=\"/projects/\">Projects</a>"
          "<a href=\"/cv.html\">CV</a>"
          "<a href=\"/library.html\">Library</a>"
          "</nav>")
  "Site title and navigation bar inserted at the top of every page.")

(defun my/post-footer (info)
  "Journal entry footer showing the #+date from INFO; empty if there is none."
  (let ((date (org-export-get-date info "%B %-d, %Y")))
    (if date
        (format "<p class=\"post-meta\">Published %s</p>" date)
      "")))

;;; Journal index

(defun my/journal-sitemap-entry (entry style project)
  "Format a journal index ENTRY as \"DATE — TITLE\"."
  (if (directory-name-p entry)
      (org-publish-sitemap-default-entry entry style project)
    (format "%s — [[file:%s][%s]]"
            (format-time-string "%Y-%m-%d" (org-publish-find-date entry project))
            entry
            (org-publish-find-title entry project))))

(defvar my/journal-intro (expand-file-name "content/journal-intro.org")
  "Org file whose contents appear above the entry list on the journal index.")

(defun my/journal-sitemap (title list)
  "Render the journal index page with TITLE from LIST of entries.
The contents of `my/journal-intro', if it exists, go above the list."
  (concat "#+title: " title "\n"
          "#+options: title:t\n\n"
          (when (file-exists-p my/journal-intro)
            (with-temp-buffer
              (insert-file-contents my/journal-intro)
              (concat (string-trim (buffer-string)) "\n\n")))
          (org-list-to-org list)))

;;; Projects

(defvar my/common
  (list :publishing-function #'org-html-publish-to-html
        :with-toc nil
        :section-numbers nil
        :with-author nil
        :html-preamble my/nav
        :html-postamble nil)
  "Settings shared by every HTML component.")

(defun my/html-component (name &rest props)
  "Return an org-publish component NAME with PROPS merged over `my/common'.
Merging (rather than appending) avoids duplicate keys, which org-publish
and the exporter would resolve differently."
  (cons name (org-combine-plists my/common props)))

(setq org-publish-project-alist
      (list
       (my/html-component "pages"
         :base-directory "./content"
         :publishing-directory "./public"
         :exclude "journal-intro\\.org"  ; included in the journal index instead
         :recursive nil)

       (my/html-component "projects"
         :base-directory "./content/projects"
         :publishing-directory "./public/projects")

       (my/html-component "journal"
         :base-directory "./content/journal"
         :publishing-directory "./public/journal"
         :with-latex t                  ; MathJax for $..$ and \[..\]
         :auto-sitemap t
         :sitemap-filename "index.org"
         :sitemap-title "Journal"
         :sitemap-sort-files 'anti-chronologically
         :sitemap-format-entry #'my/journal-sitemap-entry
         :sitemap-function #'my/journal-sitemap
         :html-postamble #'my/post-footer)

       '("static"
         :base-directory "./static"
         :base-extension "css\\|js\\|png\\|jpe?g\\|gif\\|svg\\|webp\\|ico\\|pdf\\|woff2?"
         :publishing-directory "./public"
         :recursive t
         :publishing-function org-publish-attachment)

       '("site" :components ("pages" "projects" "journal" "static"))))

(org-publish "site" t)

(message "Build complete")
