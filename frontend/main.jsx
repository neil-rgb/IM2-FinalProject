import React, { useEffect, useLayoutEffect, useRef, useState } from "react";
import { createRoot } from "react-dom/client";
import {
  BrowserRouter,
  Link,
  matchPath,
  Route,
  Routes,
  useLocation,
  useNavigate,
  useSearchParams,
} from "react-router";
import {
  QueryClient,
  QueryClientProvider,
  useMutation,
  useQuery,
  useQueryClient,
} from "@tanstack/react-query";
import "./react.css";
import { StorageExplorer, StorageHeading, storageHref, storageLevelSummary, quantity, cabinetLabel, storageLocationLabel } from "./StorageExplorer.jsx";
import albayLocations from "../includes/albay-locations.json";
import sorsogonLocations from "../includes/sorsogon-locations.json";

const base = document.getElementById("btrack-app").dataset.base;
const url = (path) => base + path;
const barangayProvinces = [albayLocations, sorsogonLocations];
const storageCode = ({ cabinet, drawer, folder }) => {
  const part = (value, prefix, width = 1) => {
    const digits = String(value).match(/\d+/)?.[0];
    if (digits) return `${prefix}${String(Number(digits)).padStart(width, "0")}`;
    const suffix = String(value).replace(/^(cabinet|drawer|folder)\s*/i, "").replace(/[^a-z0-9]/gi, "").toUpperCase();
    return `${prefix}${suffix || "0"}`;
  };
  return `${part(cabinet, "C")}-${part(drawer, "D")}-${part(folder, "F", 2)}`;
};
const client = new QueryClient({
  defaultOptions: {
    queries: { staleTime: 15000, retry: 1 },
    mutations: { retry: false },
  },
});

async function request(path, options = {}) {
  const response = await fetch(url(path), {
    credentials: "same-origin",
    ...options,
  });
  const result = await response.json();
  if (response.status === 401) {
    window.location.assign(url("login.php?notice=unauthorized"));
    throw new Error(result.message || "Sign in again to continue.");
  }
  if (response.status === 403)
    throw new Error(result.message || "This account is inactive.");
  if (!response.ok)
    throw new Error(result.message || "The request could not be completed.");
  return result;
}

function Icon({ name }) {
  const paths = {
    menu: "M4 6h16M4 12h16M4 18h16",
    search: "M16 16l5 5M18 10a8 8 0 1 1-16 0 8 8 0 0 1 16 0",
    filter: "M4 7h16M7 12h10m-7 5h4",
    record: "M5 3h10l5 5v13H5zM15 3v6h5M8 13h8M8 17h8",
    folder: "M3 7h7l2 2h9v12H3zM3 7V4h7l2 3",
    building:
      "M3 21h18M5 21V8l7-4 7 4v13M9 10h1M14 10h1M9 14h1M14 14h1M11 21v-4h2v4",
    reports: "M4 19V5m0 14h16M8 16v-4m4 4V8m4 8V5",
    exit: "M10 4H5v16h5M14 8l4 4-4 4M18 12H9",
    plus: "M12 4v16M4 12h16",
    edit: "M4 20l1-5L17 3l4 4L9 19zM14 6l4 4",
  };
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path d={paths[name] || paths.record} />
    </svg>
  );
}

function ErrorMessage({ error, retry }) {
  if (!error) return null;
  return (
    <div className="modal-error-summary" role="alert">
      {error.message || error}
      {retry && (
        <button className="button button--secondary" onClick={retry}>
          Try again
        </button>
      )}
    </div>
  );
}

function useSave(data, notify) {
  const cache = useQueryClient();
  return useMutation({
    mutationFn: async ({ path, body }) => {
      body.set("_token", data.csrf);
      const result = await request(path, {
        method: "POST",
        body,
        headers: { "X-BTRACK-React": "1" },
      });
      if (result.redirect?.includes("login.php")) {
        window.location.assign(url("login.php?notice=unauthorized"));
        throw new Error("Sign in again to continue.");
      }
      if (!result.ok) {
        throw new Error(
          Object.values(result.errors || {}).join(" ") ||
            result.notice?.message ||
            "Review the form and try again.",
        );
      }
      return result;
    },
    onSuccess: async (result) => {
      await cache.invalidateQueries();
      notify(result.notice?.message || "Saved successfully.");
    },
  });
}

function Popup({ title, children, onClose, kind = "confirmation" }) {
  const dialog = useRef(null);
  useEffect(() => {
    const previous = document.activeElement;
    dialog.current.showModal();
    return () => previous?.focus();
  }, []);
  return (
    <dialog
      ref={dialog}
      className={`document-modal react-dialog popup-panel popup-panel--${kind}`}
      aria-label={title}
      onCancel={(event) => {
        event.preventDefault();
        onClose();
      }}
    >
      <header className="document-modal__header">
        <h2>{title}</h2>
        <button
          type="button"
          className="button button--secondary popup-close"
          onClick={onClose}
          aria-label="Close dialog"
        >
          <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" strokeWidth="1.75" aria-hidden="true"><path d="m6 6 12 12M18 6 6 18" /></svg>
        </button>
      </header>
      {children}
    </dialog>
  );
}

function DocumentForm({ data, document, notify, onDone, onCancel }) {
  const save = useSave(data, notify);
  const committeeName = data.committees.find((item) => String(item.committee_id) === String(document?.committee_id))?.label || "";
  const [committee, setCommittee] = useState(committeeName);
  const [category, setCategory] = useState(String(document?.type_id || ""));
  const [direction, setDirection] = useState(document?.direction || "Incoming");
  const [folder, setFolder] = useState(String(document?.location_id || ""));
  const [folderOpen, setFolderOpen] = useState(false);
  const [pickerCabinet, setPickerCabinet] = useState("");
  const [folderNotice, setFolderNotice] = useState("");
  const [createdFolderId, setCreatedFolderId] = useState(null);
  const folderCache = useQueryClient();
  const addFolder = useMutation({
    mutationFn: async ({ cabinet, drawer }) => {
      const body = new FormData();
      body.set('_action', 'add_folder'); body.set('_token', data.csrf);
      body.set('cabinet', cabinet); body.set('drawer', drawer);
      return request('api.php', { method: 'POST', body });
    },
    onSuccess: async (result, variables) => {
      setCreatedFolderId(String(result.location_id));
      await folderCache.invalidateQueries({ queryKey: ['workspace'] });
      setFolderNotice(`${variables.drawer}: ${result.folder.replace(/^Folder\s+0*(\d+)$/i, (_, n) => `Folder ${Number(n)}`)} created. Select it to continue.`);
    },
  });
  const editing = Boolean(document);
  const folderInfo = (location) => {
    const isCurrent = editing && String(location.location_id) === String(document.location_id);
    const count = Math.max(0, Number(location.document_count) - (isCurrent ? 1 : 0));
    const spaces = Math.max(0, 10 - count);
    return { spaces };
  };
  const folderGroups = data.locations.reduce((groups, location) => {
    const label = cabinetLabel(location.cabinet);
    if (!groups.has(label)) groups.set(label, []);
    groups.get(label).push(location);
    return groups;
  }, new Map());
  const selectedLocation = data.locations.find((location) => String(location.location_id) === folder);
  const submit = async (event) => {
    event.preventDefault();
    if (!folder || !selectedLocation || !folderInfo(selectedLocation).spaces) { setFolderOpen(true); return; }
    const body = new FormData(event.currentTarget);
    if (editing) body.set("document_id", document.document_id);
    else body.set("_action", "create_document");
    try {
      await save.mutateAsync({
        path: editing ? "documents/update.php" : "dashboard.php?add=1",
        body,
      });
      onDone();
    } catch {
      /* The mutation error remains beside the form. */
    }
  };
  return (
    <form className={`react-form document-entry-form document-entry-form--compact${editing ? " document-entry-form--edit" : ""}`} onSubmit={submit}>
      <ErrorMessage error={save.error} />
      <fieldset disabled={save.isPending}>
        <div className="document-entry-sections">
        <section className="document-entry-main" aria-label="Document details">
        {editing && <h2>Document details</h2>}
        <div className="modal-form-grid">
          <label className="modal-field modal-field--wide">
            <span>Document title *</span>
            <input
              name="title"
              autoFocus={!editing}
              required
              maxLength={150}
              defaultValue={document?.title || ""}
            />
          </label>
          <label className="modal-field">
            <span>Document type *</span>
            <select
              name={editing ? "category" : "type_id"}
              value={category}
              onChange={(event) => setCategory(event.target.value)}
              required
            >
              <option value="">Choose document type</option>
              {data.types.map((type) => (
                <option key={type.type_id} value={type.type_id}>
                  {type.label}
                </option>
              ))}
            </select>
          </label>
          <label className="modal-field">
            <span>Direction *</span>
            <select
              name="direction"
              value={direction}
              onChange={(event) => setDirection(event.target.value)}
            >
              <option>Incoming</option>
              <option>Outgoing</option>
            </select>
          </label>
          <label className="modal-field">
            <span>
              {direction === "Incoming"
                ? "Received from / Sender"
                : "Sent to / Recipient"}{" "}
              *
            </span>
            <input
              name="sender_recipient"
              required
              maxLength={100}
              defaultValue={document?.sender_recipient || ""}
            />
          </label>
          <label className="modal-field">
            <span>
              Date {direction === "Incoming" ? "received" : "released"} *
            </span>
            <input
              type="date"
              name="date_received"
              required
              max={data.today}
              defaultValue={document?.date_received || data.today}
            />
          </label>
        </div>
        </section>
        <section className="document-entry-filing" aria-label="Paper filing">
        {editing && <h2>Paper filing</h2>}
        <div className="modal-form-grid">
          <label className="modal-field modal-field--wide">
            <span>Responsible committee (Optional)</span>
            <input name="committee_name" maxLength={100} list="committee-suggestions" value={committee} onChange={(event) => setCommittee(event.target.value)} autoComplete="off" />
            <datalist id="committee-suggestions">{data.committees.map((item) => <option key={item.committee_id} value={item.label} />)}</datalist>
            <small className="modal-field__hint">Leave blank if no committee is assigned.</small>
          </label>
          <div className="modal-field modal-field--wide document-entry-location">
            <span id="folder-location-label">Original paper folder *</span>
            {editing ? <select name="location_id" disabled={data.locations.length === 0} required value={folder} onChange={(event) => setFolder(event.target.value)}>
              <option value="">{data.locations.length ? "Choose folder" : "No storage folders available"}</option>
              {data.locations.map((location) => { const { spaces } = folderInfo(location); return <option key={location.location_id} value={location.location_id} disabled={!spaces}>{storageCode(location)} — {spaces ? `${spaces} ${spaces === 1 ? 'slot' : 'slots'} available` : 'Full'}</option>; })}
            </select> : <div className="folder-picker" onBlur={(event) => { if (!event.currentTarget.contains(event.relatedTarget)) setFolderOpen(false); }} onKeyDown={(event) => { if (event.key === "Escape") { setFolderOpen(false); event.currentTarget.querySelector('.folder-picker-trigger')?.focus(); } }}>
              <input type="hidden" name="location_id" value={folder} />
              <button type="button" className="folder-picker-trigger" aria-labelledby="folder-location-label folder-picker-value" aria-expanded={folderOpen} aria-controls="folder-picker-options" disabled={!data.locations.length} onClick={() => { if (!folderOpen) setPickerCabinet(""); setFolderOpen(!folderOpen); }}>
                <span id="folder-picker-value">{selectedLocation ? `${cabinetLabel(selectedLocation.cabinet)} | ${selectedLocation.drawer} | ${selectedLocation.folder.replace(/^Folder\s+0*(\d+)$/i, (_, n) => `Folder ${Number(n)}`)}` : "Choose folder"}</span>
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="m6 9 6 6 6-6" fill="none" stroke="currentColor" strokeWidth="2" /></svg>
              </button>
              {folderOpen && <div id="folder-picker-options" className="folder-picker-options" aria-label="Available folders">
                {!pickerCabinet ? <div className="folder-picker-cabinets"><h3>Choose a cabinet</h3>{[...folderGroups.keys()].map((group) => <button type="button" className="folder-picker-cabinet" key={group} onClick={() => setPickerCabinet(group)}>{group}<span aria-hidden="true">›</span></button>)}</div> : <>
                <div className="folder-picker-toolbar"><button type="button" className="folder-picker-back" onClick={() => { setPickerCabinet(""); setFolderNotice(""); addFolder.reset(); }}>‹ &nbsp; All cabinets</button><h3>{pickerCabinet}</h3></div>
                {[...folderGroups].filter(([group]) => group === pickerCabinet).map(([group, locations]) => <section key={group} className="folder-picker-group" aria-label={group}>
                  {folderNotice && <p className="folder-picker-notice" role="status">{folderNotice}</p>}
                  {addFolder.error && <p className="folder-picker-create-error" role="alert">{addFolder.error.message}</p>}
                  <div className="folder-picker-drawer-grid">
                  {[...new Set(locations.map((location) => location.drawer))].map((drawer) => <div className="folder-picker-drawer" key={drawer}>
                    <h4>{drawer}</h4>
                    <div className="folder-picker-drawer-folders">
                    {locations.filter((location) => location.drawer === drawer).map((location) => { const { spaces } = folderInfo(location); const isNew = String(location.location_id) === createdFolderId; return <button type="button" key={location.location_id} disabled={!spaces} className={`folder-picker-option${isNew ? " is-new" : ""}`} aria-label={`${group}, ${drawer}, ${location.folder}, ${spaces ? `${spaces} ${spaces === 1 ? "slot" : "slots"} available` : "Full"}`} onClick={() => { setFolder(String(location.location_id)); setFolderOpen(false); }}>
                      <span>{location.folder.replace(/^Folder\s+0*(\d+)$/i, (_, n) => `Folder ${Number(n)}`)}{isNew && <span className="folder-picker-new">New</span>}</span><span>{spaces ? `${spaces} ${spaces === 1 ? "slot" : "slots"} available` : "Full"}</span>
                    </button>; })}
                    <button type="button" className="folder-picker-add-slot" aria-disabled={addFolder.isPending || locations.filter((item) => item.drawer === drawer).length >= 10 || undefined} aria-label={`Add folder to ${group}, ${drawer}`} onClick={() => { if (addFolder.isPending || locations.filter((item) => item.drawer === drawer).length >= 10) return; setFolderNotice(""); addFolder.mutate({ cabinet: locations[0].cabinet, drawer }); }}>{locations.filter((item) => item.drawer === drawer).length >= 10 ? 'Full' : addFolder.isPending ? 'Adding…' : '+ Add folder'}</button>
                    </div>
                  </div>)}
                  </div>
                </section>)}
                </>}
              </div>}
            </div>}
            {selectedLocation && !folderInfo(selectedLocation).spaces && <small role="alert">This folder is full. Choose another folder.</small>}
          </div>
        </div>
        </section>
        </div>
        <div className="form-actions">
          <button
            className="button button--secondary"
            type="button"
            onClick={onCancel}
          >
            Cancel
          </button>
          <button className="button button--primary" type="submit">
            {save.isPending
              ? "Saving…"
              : editing
                ? "Save changes"
                : "Record document"}
          </button>
        </div>
      </fieldset>
    </form>
  );
}

function BoardDrawer({ drawer, folders, onOpen }) {
  return <div className="board-drawer-group"><button type="button" className="board-drawer" onClick={onOpen}>
    <span className="board-drawer-handle" aria-hidden="true" />
    <span className="board-drawer-label"><strong>{drawer}</strong><small><span className="board-drawer-count">{folders.length}</span>{folders.length === 1 ? 'folder' : 'folders'}</small></span>
  </button></div>;
}

function BoardDrawerPanel({ cabinet, drawer, folders, params, onBack, initialFolder = null, onShowFolders }) {
  const [activeFolder, setActiveFolder] = useState(initialFolder);
  const query = useQuery({
    queryKey: ['board-folder', activeFolder, params.toString()],
    queryFn: () => { const queryParams = new URLSearchParams(params); queryParams.set('folder_id', activeFolder); queryParams.delete('page'); return request(`api.php?${queryParams}`); },
    enabled: Boolean(activeFolder),
  });
  return <section className="board-drawer-view" aria-label={`${cabinet} / ${drawer}`}>
      <div className="board-drawer-panel">
      <div className="board-view-header"><button type="button" className="board-folder-back" onClick={activeFolder ? () => { setActiveFolder(null); onShowFolders(); } : onBack}>{activeFolder ? '‹ All folders' : '‹ All drawers'}</button>
      <h2>{cabinet} / {drawer}{activeFolder && <> / {(folders.find((folder) => String(folder.location_id) === activeFolder)?.folder || '').replace(/^Folder\s+0*(\d+)$/i, (_, n) => `Folder ${Number(n)}`)}</>}</h2><span>{activeFolder && query.data ? quantity(query.data.pagination.total, 'document') : quantity(folders.length, 'folder')}</span></div>
      {!activeFolder ? <div className="board-folder-grid">{folders.map((folder) => <div className="board-folder-item" key={folder.location_id}><button type="button" className="document-folder board-folder-cover" aria-label={`Open ${folder.folder}, ${quantity(folder.document_count, 'document')}`} onClick={() => setActiveFolder(String(folder.location_id))}><strong>{folder.folder.replace(/^Folder\s+0*(\d+)$/i, (_, n) => `Folder ${Number(n)}`)}</strong><span>{quantity(folder.document_count, 'document')}</span></button></div>)}</div> : <>
        {query.isPending ? <p role="status">Loading documents…</p> : query.error ? <div role="alert"><p>Could not load documents.</p><button type="button" className="button button--secondary" onClick={() => query.refetch()}>Try again</button></div> : query.data.documents.length ? <RecordTable documents={query.data.documents} showCategory={false} /> : <p>No documents match the current filters in this folder.</p>}
      </>}
      </div>
  </section>;
}

function Records({ data, list, notify }) {
  const [params, setParams] = useSearchParams();
  const [adding, setAdding] = useState(false);
  const linkedFolder = !list ? data.locations.find((folder) => String(folder.location_id) === params.get('open_folder')) : null;
  const linkedDrawer = linkedFolder || (!list ? data.locations.find((folder) => String(folder.location_id) === params.get('open_drawer')) : null);
  const [boardSelection, setBoardSelection] = useState(() => linkedDrawer ? { cabinet: linkedDrawer.cabinet, drawer: linkedDrawer.drawer } : null);
  const closeLinkedFolder = (showFolders = false) => {
    if (params.has('open_folder') || params.has('open_drawer')) {
      const next = new URLSearchParams(params);
      next.delete('open_folder');
      next.delete('open_drawer');
      if (showFolders && linkedDrawer) next.set('open_drawer', String(linkedDrawer.location_id));
      setParams(next, { replace: true });
    }
  };
  const suffix = params.toString() ? `?${params}` : "";
  const boardParams = new URLSearchParams(params);
  boardParams.delete("category");
  ["cabinet", "drawer", "folder_id", "open_folder", "open_drawer", "page"].forEach((key) => boardParams.delete(key));
  const boardSuffix = boardParams.toString() ? `?${boardParams}` : "";
  const categories = [...data.types].sort((a, b) => a.label.localeCompare(b.label));
  const docs = data.documents.filter(
    (document) =>
      (!params.get("search") ||
        `${document.tracking} ${document.title}`
          .toLowerCase()
          .includes(params.get("search").toLowerCase())) &&
      (!params.get("year") ||
        document.recorded.startsWith(params.get("year"))) &&
      (!list || !params.get("category") || document.category === params.get("category")) &&
      (!params.get("status") || document.status === params.get("status")),
  );
  const close = () => {
    setAdding(false);
    if (params.has("add")) {
      params.delete("add");
      setParams(params, { replace: true });
    }
  };
  return (
    <>
      <section className="page-heading">
        <div className="page-title-lockup">
          <span className="react-barangay">
            <Icon name="building" />
          </span>
          <div className="page-title-copy">
            <h1>{data.profile?.barangay_name || "BARANGAY SAN ROQUE"}</h1>
            <p>
              {data.profile?.location || "Santo Domingo, Albay, Philippines"}
            </p>
          </div>
        </div>
      </section>
      <div className="records-toolbar">
        <nav className="dashboard-tabs" aria-label="Record view">
          <Link
            to={`/dashboard.php${boardSuffix}`}
            className={!list ? "is-active" : ""}
            aria-current={!list ? "page" : undefined}
          >
            Board
          </Link>
          <Link
            to={`/documents/index.php${suffix}`}
            className={list ? "is-active" : ""}
            aria-current={list ? "page" : undefined}
          >
            List
          </Link>
        </nav>
        <button
          className="button button--primary"
          onClick={() => setAdding(true)}
        >
          <Icon name="plus" />
          Record document
        </button>
        {list && (
          <label className="list-category-control">
            <select
              className="list-category-select"
              aria-label="Filter by document type"
              value={params.get("category") || ""}
              onChange={(event) => {
                const next = new URLSearchParams(params);
                next.delete("id");
                next.delete("from");
                next.delete("page");
                event.target.value ? next.set("category", event.target.value) : next.delete("category");
                setParams(next, { replace: true });
              }}
            >
              <option value="">All document types</option>
              {categories.map((type) => (
                <option key={type.type_id} value={type.type_name}>
                  {type.label}
                </option>
              ))}
            </select>
          </label>
        )}
        <span className="react-result-count" role="status">{quantity(data.pagination.total, "record")}</span>
      </div>
      <div className="records-results" key={list ? "list" : "board"}>
        {list && docs.length === 0 && (
          <div className="list-state">
            <h3>
              {data.pagination.total
                ? "No matching records"
                : "No documents recorded yet"}
            </h3>
            <p>
              {data.pagination.total
                ? "Adjust the search or clear your filters."
                : "Record your first document to get started."}
            </p>
            {data.pagination.total > 0 && <button className="button button--secondary" type="button" onClick={() => {
              if (!list) { setParams({}); return; }
              const next = new URLSearchParams(params);
              ["search", "year", "status", "category", "page"].forEach((key) => next.delete(key));
              setParams(next);
            }}>Clear search and filters</button>}
          </div>
        )}
        {(list ? (docs.length > 0 &&
          <RecordTable documents={docs} showCategory={false} />
        ) : boardSelection ? <BoardDrawerPanel key={`${boardSelection.cabinet}-${boardSelection.drawer}`} cabinet={cabinetLabel(boardSelection.cabinet)} drawer={boardSelection.drawer} folders={data.locations.filter((item) => item.cabinet === boardSelection.cabinet && item.drawer === boardSelection.drawer)} params={params} initialFolder={linkedFolder ? String(linkedFolder.location_id) : null} onShowFolders={() => closeLinkedFolder(true)} onBack={() => { setBoardSelection(null); closeLinkedFolder(); }} /> : (
          <section className="cabinet-board" aria-label="Document cabinets" tabIndex={0}>
            {data.types.map((type) => (
              <article className="cabinet" key={type.type_id}>
                <header className="cabinet-header">
                  <h3 title={type.label}>{type.label}</h3>
                  <span className="cabinet-count" aria-label={`${docs.filter((d) => d.category === type.type_name).length} records`}>
                    {docs.filter((d) => d.category === type.type_name).length}
                  </span>
                  <p className="cabinet-number">
                    CABINET {type.type_id - 400}
                  </p>
                </header>
                <div className="cabinet-body">
                  {(() => { const locations = data.locations.filter((location) => Number(location.cabinet.match(/\d+/)?.[0]) === Number(type.type_id) - 400); const drawers = [...new Set(locations.map((location) => location.drawer))].sort((a, b) => a.localeCompare(b, undefined, { numeric: true })); return drawers.length ? drawers.map((drawer) => <BoardDrawer key={drawer} drawer={drawer} folders={locations.filter((location) => location.drawer === drawer)} onOpen={() => setBoardSelection({ cabinet: locations[0].cabinet, drawer })} />) : <p className="cabinet-empty-message">No drawers configured.</p>; })()}
                </div>
              </article>
            ))}
          </section>
        ))}
      </div>
      <RecordPagination pagination={data.pagination} />
      {(adding || params.has("add")) && (
        <Popup title="Record document" onClose={close} kind="form">
          <DocumentForm
            data={data}
            notify={notify}
            onDone={close}
            onCancel={close}
          />
        </Popup>
      )}
    </>
  );
}

function RecordTable({ documents, showCategory = true, origin = "list" }) {
  const location = useLocation();
  const params = new URLSearchParams(location.search);
  params.delete("id");
  params.delete("profile");
  ["cabinet", "drawer", "folder_id", "storage"].forEach((key) => params.delete(key));
  params.set("from", origin);
  return (
    <div className={`record-table-wrap document-list-wrap${origin === "folder" ? " storage-document-table" : ""}`} role="region" aria-label="Document records" tabIndex={0}>
      <table className="record-table document-list-table">
        <caption className="sr-only">{showCategory ? "Document records with document type, processing status, and date recorded" : "Document records with processing status and date recorded"}</caption>
        <colgroup><col className="list-code-column" /><col />{showCategory && <col className="list-category-column" />}<col className="list-status-column" /><col className="list-date-column" /></colgroup>
        <thead>
          <tr>
            <th scope="col">Document code</th>
            <th scope="col">Document title</th>
            {showCategory && <th scope="col">Document type</th>}
            <th scope="col">Status</th>
            <th scope="col">Recorded</th>
          </tr>
        </thead>
        <tbody>
          {documents.map((document) => (
            <tr key={document.id}>
              <td>{document.tracking}</td>
              <td>
                <Link
                  className="record-title"
                  reloadDocument
                  to={`/documents/view.php?id=${document.id}&${params}`}
                >
                  {document.title}
                </Link>
                {origin === "folder" && !document.committee_id && <small className="folder-assignment-note">Committee not set</small>}
              </td>
              {showCategory && <td>{document.category_label}</td>}
              <td><span className={`list-record-status list-record-status--${document.status.toLowerCase().replaceAll(" ", "-")}`}>{document.status}</span></td>
              <td><time dateTime={document.recorded_at.slice(0, 10)}>{document.recorded_at.slice(0, 10)}</time></td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

function RecordPagination({ pagination, label = "records" }) {
  const [params, setParams] = useSearchParams();
  if (!pagination || pagination.total === 0) return null;

  const goToPage = (page) => {
    const next = new URLSearchParams(params);
    if (page <= 1) next.delete("page");
    else next.set("page", String(page));
    setParams(next);
  };

  return (
    <nav className="record-pagination" aria-label={`${label} pages`}>
      <p aria-live="polite">
        Showing {pagination.start}–{pagination.end} of {pagination.total} {label}
      </p>
      {pagination.total_pages > 1 && (
        <div className="record-pagination-controls">
          <button
            className="button button--secondary"
            type="button"
            disabled={pagination.page <= 1}
            onClick={() => goToPage(pagination.page - 1)}
          >
            Previous
          </button>
          <span>Page {pagination.page} of {pagination.total_pages}</span>
          <button
            className="button button--secondary"
            type="button"
            disabled={pagination.page >= pagination.total_pages}
            onClick={() => goToPage(pagination.page + 1)}
          >
            Next
          </button>
        </div>
      )}
    </nav>
  );
}

function OriginalRecordPage() {
  const location = useLocation();
  useEffect(() => {
    window.location.replace(url(`documents/view.php${location.search}`));
  }, [location.search]);
  return <div className="page-transition-placeholder" aria-busy="true" aria-label="Opening record" />;
}

function Record({ data, notify, editing }) {
  const [params] = useSearchParams();
  const id = params.get("id");
  const navigate = useNavigate();
  const query = useQuery({
    queryKey: ["record", id],
    queryFn: () => request(`api.php?record=${encodeURIComponent(id || "")}`),
  });
  const save = useSave(data, notify);
  const [changingStatus, setChangingStatus] = useState(false);
  if (query.isPending) return <div className="page-transition-placeholder" aria-busy="true" aria-label="Opening record" />;
  if (query.error)
    return <ErrorMessage error={query.error} retry={query.refetch} />;
  const document = query.data.document;
  const next =
    document.status === "Pending"
      ? "In Process"
      : document.status === "In Process"
        ? "Completed"
        : null;
  const type = data.types.find(
    (type) => String(type.type_id) === String(document.type_id),
  );
  const committee = data.committees.find(
    (committee) => String(committee.committee_id) === String(document.committee_id),
  );
  const folder = data.locations.find(
    (folder) => String(folder.location_id) === String(document.location_id),
  );
  const recordPath = `/documents/view.php?${params}`;
  const perform = async (event) => {
    event.preventDefault();
    const body = new FormData(event.currentTarget);
    body.set("document_id", document.document_id);
    body.set("current_status", document.status);
    try {
      await save.mutateAsync({ path: "documents/status.php", body });
      setChangingStatus(false);
    } catch {
      /* Keep the dialog and its entered remark open for correction. */
    }
  };
  if (editing)
    return (
      <>
        <header className="record-detail-heading document-edit-heading">
          <h1>Edit document details</h1>
          <span>{document.tracking_number}</span>
        </header>
        <section className="record-detail-panel document-edit-panel">
          <DocumentForm
            key={id}
            data={data}
            document={document}
            notify={notify}
            onDone={() => navigate(recordPath)}
            onCancel={() => navigate(recordPath)}
          />
        </section>
      </>
    );
  return (
    <>
      <header className="record-detail-heading record-overview-heading">
        <div className="record-detail-title">
          <p>{document.tracking_number}</p>
          <h1>{document.title}</h1>
        </div>
        <div className="react-actions">
          <span className="record-status">{document.status}</span>
          {next && (
            <button className="button button--secondary" onClick={() => {
              save.reset();
              setChangingStatus(true);
            }}>
              Change status
            </button>
          )}
          <Link className="button button--primary" to={`/documents/edit.php?${params}`}>
            <Icon name="edit" />
            Edit details
          </Link>
        </div>
      </header>
      <div className="record-detail-columns record-overview-columns">
        <section className="record-detail-panel">
          <h2>Document details</h2>
          <dl className="react-details">
            {[
              ["Document type", type?.label],
              ["Responsible committee", committee?.label || "Not assigned"],
              ["Direction", document.direction],
              ["Sender / Recipient", document.sender_recipient],
              ["Date received / released", document.date_received],
            ].map(([label, value]) => (
              <div key={label}>
                <dt>{label}</dt>
                <dd>{value}</dd>
              </div>
            ))}
          </dl>
        </section>
        <section className="record-detail-panel">
          <h2>Filing and entry</h2>
          <dl className="react-details">
            <div>
              <dt>Original paper location</dt>
              <dd>
                {folder
                  ? storageCode(folder)
                  : "Legacy storage location"}
              </dd>
            </div>
            <div>
              <dt>Recorded by</dt>
              <dd>{document.recorded_by_name}</dd>
            </div>
            <div>
              <dt>Date recorded</dt>
              <dd>{document.created_at}</dd>
            </div>
          </dl>
        </section>
      </div>
      <section className="record-detail-panel react-history">
        <h2>Processing history</h2>
        <div className="record-table-wrap">
          <table className="record-table">
            <thead>
              <tr>
                <th>Date</th>
                <th>Action</th>
                <th>Handled by</th>
                <th>Details</th>
              </tr>
            </thead>
            <tbody>
              {query.data.history.map((row) => (
                <tr key={row.history_id}>
                  <td>{row.action_date}</td>
                  <td>{row.action_type}</td>
                  <td>{row.handled_by_name}</td>
                  <td>
                    {row.remarks}
                    {row.new_status ? ` · ${row.new_status}` : ""}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
      {changingStatus && (
        <Popup
          title={`Change status to ${next}?`}
          onClose={() => !save.isPending && setChangingStatus(false)}
        >
          <form className="react-form" onSubmit={perform}>
            <ErrorMessage error={save.error} />
            <label className="modal-field">
              <span>Processing remark *</span>
              <textarea name="remarks" required maxLength={255} />
            </label>
            <div className="form-actions">
              <button
                type="button"
                disabled={save.isPending}
                className="button button--secondary"
                onClick={() => setChangingStatus(false)}
              >
                Cancel
              </button>
              <button
                className="button button--primary"
                disabled={save.isPending}
              >
                {save.isPending ? "Saving…" : "Confirm"}
              </button>
            </div>
          </form>
        </Popup>
      )}
    </>
  );
}

function Reports({ data }) {
  const [params, setParams] = useSearchParams();
  const selectedStatus = ["Pending", "In Process", "Completed"].includes(params.get("status"))
    ? params.get("status")
    : "";
  const reportTypes = ["Pending", "In Process", "Completed"].map((status) => ({
    status,
    count: data.status_counts?.[status] || 0,
  }));
  const rows = selectedStatus
    ? data.documents.filter((row) => row.status === selectedStatus)
    : [];
  const printDate = new Intl.DateTimeFormat("en-PH", {
    year: "numeric", month: "long", day: "numeric",
  }).format(new Date());

  return (
    <section className="report-page" aria-labelledby="report-page-title">
      <header className="report-page-heading">
        <div>
          <p className="report-eyebrow">PRINTABLE SUMMARIES</p>
          <h1 id="report-page-title">Document reports</h1>
          <p>Choose a processing report to preview or print.</p>
        </div>
        {selectedStatus && rows.length > 0 && <button className="button button--primary report-print-button" type="button" onClick={() => window.print()}>Print this page</button>}
      </header>

      <p className="report-print-meta">
        {data.profile?.barangay_name || "Barangay records"} · {selectedStatus ? `${selectedStatus} documents` : "documents"} · Generated {printDate}
      </p>

      <nav className="report-type-picker" aria-label="Choose a report">
        {reportTypes.map(({ status, count }) => (
          <Link
            className={`report-type-option${selectedStatus === status ? " is-active" : ""}`}
            key={status}
            to={`/reports/index.php?status=${encodeURIComponent(status)}`}
            aria-current={selectedStatus === status ? "page" : undefined}
          >
            <span className="report-type-option__copy">
              <strong>{status} documents</strong>
            <span>{status === "Pending" ? "Awaiting action" : status === "In Process" ? "Currently being handled" : "Finished processing"}</span>
            </span>
            <span className="report-type-option__count">{count}</span>
          </Link>
        ))}
      </nav>

      {!selectedStatus ? (
        <section className="report-empty report-prompt">
          <h2>Select a report</h2>
          <p>Choose a status above to see its print-ready document list.</p>
        </section>
      ) : rows.length === 0 ? (
        <section className="report-empty" aria-live="polite">
          <h2>No {selectedStatus.toLowerCase()} documents</h2>
          <p>This report will include documents when their status is {selectedStatus.toLowerCase()}.</p>
        </section>
      ) : (
        <>
        <div className="report-selected-heading">
          <div><h2>{selectedStatus} documents</h2><p>{data.pagination.total} {data.pagination.total === 1 ? "document" : "documents"} · showing {data.pagination.start}–{data.pagination.end} · sorted by date recorded, newest first</p></div>
        </div>
        <div className="record-table-wrap report-table-wrap" role="region" aria-label={`${selectedStatus} document report`} tabIndex={0}>
          <table className="record-table report-table">
            <caption className="sr-only">Printable list of {selectedStatus.toLowerCase()} documents with document type, received or released date, paper location, and date recorded</caption>
            <thead><tr>
              <th scope="col">Document ID</th>
              <th scope="col">Document title</th>
              <th scope="col">Document type</th>
              <th scope="col">Received / released</th>
              <th scope="col">Paper location</th>
              <th scope="col">Date recorded</th>
            </tr></thead>
            <tbody>{rows.map((row) => (
              <tr key={row.id}>
                <td><strong>{row.tracking}</strong></td>
                <td><Link className="record-title" reloadDocument to={`/documents/view.php?id=${row.id}`}>{row.title}</Link></td>
                <td>{row.category_label}</td>
                <td>{row.recorded}</td>
                <td>{storageLocationLabel(row.location)}</td>
                <td>{String(row.recorded_at || "").slice(0, 10)}</td>
              </tr>
            ))}</tbody>
          </table>
        </div>
        <RecordPagination pagination={data.pagination} label={`${selectedStatus.toLowerCase()} documents`} />
        </>
      )}
    </section>
  );
}

function Profile({ data, notify, onClose }) {
  const save = useSave(data, notify);
  const [cityCode, setCityCode] = useState(data.profile?.city_code || "");
  const [barangayCode, setBarangayCode] = useState(data.profile?.barangay_code || "");
  const [province, setProvince] = useState(() =>
    barangayProvinces.find(place => place.localities[cityCode])?.province || ""
  );
  const [officeAddress, setOfficeAddress] = useState(data.profile?.office_address || "");
  const provinceField = useRef(null);
  const provinceLocations = barangayProvinces.find(place => place.province === province)?.localities || {};
  const locality = provinceLocations[cityCode];

  useEffect(() => {
    provinceField.current?.focus({ preventScroll: true });
  }, []);

  return (
    <section className="sidebar-profile-editor" aria-labelledby="barangay-profile-title">
      <header className="sidebar-profile-editor__heading">
        <h2 id="barangay-profile-title">Barangay info</h2>
      </header>
      <form
        className="sidebar-profile-form"
        aria-busy={save.isPending}
        onSubmit={async (event) => {
          event.preventDefault();
          const body = new FormData(event.currentTarget);
          body.set("_action", "save_barangay_profile");
          try {
            await save.mutateAsync({ path: "dashboard.php", body });
            onClose();
          } catch {}
        }}
      >
        <ErrorMessage error={save.error} />
        <fieldset className="sidebar-profile-fields" disabled={save.isPending}>
          <fieldset className="sidebar-profile-group">
            <legend>Location</legend>
            <label className="sidebar-profile-field">
              <span>Province <b aria-hidden="true">*</b></span>
              <select ref={provinceField} name="province" value={province} required onChange={(event) => {
                setProvince(event.target.value);
                setCityCode("");
                setBarangayCode("");
              }}>
                <option value="">Choose a province</option>
                {barangayProvinces.map(place => <option key={place.province}>{place.province}</option>)}
              </select>
            </label>
            <label className="sidebar-profile-field">
              <span>City or municipality <b aria-hidden="true">*</b></span>
              <select name="city_code" value={cityCode} required disabled={!province} onChange={(event) => {
                setCityCode(event.target.value);
                setBarangayCode("");
              }}>
                <option value="">{province ? "Choose a city or municipality" : "Choose a province first"}</option>
                {Object.entries(provinceLocations)
                  .sort(([, first], [, second]) => first.name.localeCompare(second.name))
                  .map(([code, place]) => <option key={code} value={code}>{place.name}</option>)}
              </select>
            </label>
            {locality && (
              <label className="sidebar-profile-field">
                <span>Barangay <b aria-hidden="true">*</b></span>
                <select name="barangay_code" value={barangayCode} required onChange={(event) => {
                  const code = event.target.value;
                  setBarangayCode(code);
                  const name = locality.barangays[code];
                  if (name) {
                    const barangay = name.replace(/^(?:barangay|bgy\.?)\s+/i, "");
                    setOfficeAddress(`Barangay ${barangay}, ${locality.name}, ${province}, Philippines`);
                  }
                }}>
                  <option value="">Choose a barangay</option>
                  {Object.entries(locality.barangays).map(([code, name]) => (
                    <option key={code} value={code}>{name}</option>
                  ))}
                </select>
              </label>
            )}
          </fieldset>
          <fieldset className="sidebar-profile-group">
            <legend>Office details</legend>
            <label className="sidebar-profile-field">
              <span>Office address <b aria-hidden="true">*</b></span>
              <textarea name="office_address" value={officeAddress} onChange={(event) => setOfficeAddress(event.target.value)} placeholder="Street, purok, or landmark" maxLength={255} rows={2} required />
            </label>
          </fieldset>
          <div className="form-actions">
            <button type="button" className="button button--secondary" onClick={onClose}>Cancel</button>
            <button disabled={save.isPending} className="button button--primary">
              {save.isPending ? "Saving…" : "Save changes"}
            </button>
          </div>
        </fieldset>
      </form>
    </section>
  );
}

function App() {
  const location = useLocation();
  const query = useQuery({
    queryKey: ["workspace", location.search],
    queryFn: () => {
      const queryParams = new URLSearchParams(location.search);
      if (location.pathname === "/documents/index.php") ["folder_id", "cabinet", "drawer", "storage"].forEach((key) => queryParams.delete(key));
      return request(`api.php${queryParams.size ? `?${queryParams}` : ""}`);
    },
  });
  const [open, setOpen] = useState(false);
  const [filters, setFilters] = useState(false);
  const [profile, setProfile] = useState(false);
  const [notice, setNotice] = useState("");
  const [params, setParams] = useSearchParams();
  const navigate = useNavigate();
  const searchInput = useRef(null);
  const profileTrigger = useRef(null);
  const isRecordsView = matchPath("/dashboard.php", location.pathname) ||
    matchPath("/documents/index.php", location.pathname);
  const workspaceRef = useRef(null);
  const sidebarRef = useRef(null);
  const dashboardRef = useRef(null);
  const hasWorkspace = !query.isPending && !query.error;
  useLayoutEffect(() => {
    if (!hasWorkspace) return;
    const workspace = workspaceRef.current;
    const sidebar = sidebarRef.current;
    const dashboard = dashboardRef.current;
    const measure = () => {
      const width = workspace.getBoundingClientRect().width;
      if (!width) return;
      const sidebarWidth = sidebar.getBoundingClientRect().width;
      const scale = (width - sidebarWidth) / width;
      workspace.style.setProperty("--dashboard-shift", `${sidebarWidth}px`);
      workspace.style.setProperty("--dashboard-scale", String(scale));
      // Keep the page's scroll height in step with the scaled dashboard.
      const heightReduction = Math.floor(dashboard.offsetHeight * (1 - scale));
      workspace.style.setProperty("--dashboard-height-reduction", `${heightReduction}px`);
    };

    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(sidebar, { box: "border-box" });
    observer.observe(dashboard, { box: "border-box" });
    return () => observer.disconnect();
  }, [hasWorkspace]);
  useEffect(() => {
    document.body.classList.toggle("sidebar-open", open);
    return () => document.body.classList.remove("sidebar-open");
  }, [open]);
  useEffect(() => {
    if (params.has("profile")) {
      setProfile(true);
      setOpen(true);
    }
  }, [params]);
  useEffect(() => {
    if (!notice) return;
    const timer = setTimeout(() => setNotice(""), 4000);
    return () => clearTimeout(timer);
  }, [notice]);
  useEffect(() => {
    setOpen(false);
    document.title = "B-TRACK / Barangay records";
  }, [location.pathname]);
  useEffect(() => {
    const handleKey = (event) => {
      if (event.key !== "Escape" || event.defaultPrevented) return;
      const pickerOpen = CSS.supports("selector(select:open)") && document.querySelector("select:open");
      if (!pickerOpen) setOpen(false);
    };
    window.addEventListener("keydown", handleKey);
    return () => window.removeEventListener("keydown", handleKey);
  }, []);
  if (query.isPending)
    return (
      <main className="page-transition-placeholder" aria-busy="true" aria-label="Opening workspace" />
    );
  if (query.error)
    return (
      <main className="react-loading">
        <ErrorMessage error={query.error} retry={query.refetch} />
      </main>
    );
  const data = query.data;
  const changeFilter = (name, value) => {
    const next = new URLSearchParams(params);
    next.delete("id");
    next.delete("from");
    next.delete("page");
    value ? next.set(name, value) : next.delete(name);
    const destination =
      location.pathname === "/dashboard.php"
        ? "/dashboard.php"
        : "/documents/index.php";
    navigate(`${destination}?${next}`);
  };
  const pageNames = {
    "/dashboard.php": "Overview",
    "/documents/index.php": "All records",
    "/documents/view.php": "Record details",
    "/documents/edit.php": "Edit details",
    "/reports/index.php": "Reports",
  };
  const closeProfile = () => {
    setProfile(false);
    if (params.has("profile")) {
      params.delete("profile");
      setParams(params, { replace: true });
    }
    requestAnimationFrame(() => profileTrigger.current?.focus({ preventScroll: true }));
  };
  const currentRecord = data.documents.find(
    (row) => String(row.id) === params.get("id"),
  );
  const activeFilterCount = Number(Boolean(params.get("year"))) + Number(Boolean(params.get("status")));
  const clearRecordFilters = () => {
    const next = new URLSearchParams(params);
    next.delete("year");
    next.delete("category");
    next.delete("status");
    next.delete("profile");
    next.delete("id");
    next.delete("from");
    next.delete("page");
    const destination = location.pathname === "/dashboard.php" ? "/dashboard.php" : "/documents/index.php";
    navigate(`${destination}${next.size ? `?${next}` : ""}`);
  };
  const breadcrumbs = [{ label: "Overview", to: "/dashboard.php" }];
  if (location.pathname === "/documents/index.php" || params.get("from") === "folder") {
    const recordsParams = new URLSearchParams(params);
    ["storage", "cabinet", "drawer", "folder_id", "page", "id", "from"].forEach((key) => recordsParams.delete(key));
    breadcrumbs.push({ label: "All records", to: `/documents/index.php${recordsParams.size ? `?${recordsParams}` : ""}` });
  }
  if (currentRecord && params.get("from") === "list") {
    breadcrumbs.push({ label: "All records", to: "/documents/index.php" });
  }
  if (currentRecord) breadcrumbs.push({ label: currentRecord.tracking, to: `/documents/view.php?${params}` });
  if (location.pathname !== "/dashboard.php" && location.pathname !== "/documents/index.php") breadcrumbs.push({ label: pageNames[location.pathname] || "Records" });
  return (
    <>
      <a className="skip-link" href="#main-content">
        Skip to main content
      </a>
      <div className="app-shell records-workspace react-workspace" ref={workspaceRef}>
        <aside
          ref={sidebarRef}
          className={`sidebar${profile ? " is-editing-profile" : ""}`}
          id="app-sidebar"
          aria-label="Primary navigation"
          aria-hidden={!open}
          inert={!open}
          onPointerLeave={(event) => {
            if (event.pointerType === "mouse") setOpen(false);
          }}
        >
          <div className="brand-lockup">
            <span className="brand-mark">BT</span>
            <div>
              <p className="brand-name">B-TRACK</p>
              <p className="brand-caption">Barangay records</p>
            </div>
          </div>
          <div className="sidebar-content">
            {profile && (
              <Profile data={data} notify={setNotice} onClose={closeProfile} />
            )}
            <form
              hidden={profile}
              className="filters sidebar-filters"
              role="search"
              onSubmit={(event) => {
                event.preventDefault();
                changeFilter("search", searchInput.current.value);
              }}
            >
              <div className="search-control">
                <button
                  type="submit"
                  className="search-submit"
                  aria-label="Search records"
                >
                  <Icon name="search" />
                </button>
                <label className="search-field">
                  <span className="sr-only">
                    Search by title or tracking number
                  </span>
                  <input
                    key={params.get("search")}
                    ref={searchInput}
                    type="search"
                    defaultValue={params.get("search") || ""}
                    placeholder="Search"
                  />
                </label>
                <button
                  className="filter-toggle"
                  type="button"
                  aria-label={`Search filters${activeFilterCount ? `, ${activeFilterCount} active` : ""}`}
                  aria-controls="record-filter-panel"
                  aria-expanded={filters}
                  onClick={() => setFilters(!filters)}
                >
                  <Icon name="filter" />
                  {activeFilterCount > 0 && <span className="filter-count" aria-hidden="true">{activeFilterCount}</span>}
                </button>
              </div>
              {filters && (
                <div className="react-filters" id="record-filter-panel" role="group" aria-label="Record filters">
                  <div className="react-filters-heading">
                    <strong>Filters</strong>
                    <button type="button" onClick={clearRecordFilters} disabled={!activeFilterCount}>Clear</button>
                  </div>
                  <label>
                    <span>Year</span>
                    <select
                      value={params.get("year") || ""}
                      onChange={(event) =>
                        changeFilter("year", event.target.value)
                      }
                    >
                      <option value="">All years</option>
                      {(data.years || []).map((year) => (
                          <option key={year}>{year}</option>
                        ))}
                    </select>
                  </label>
                  <label>
                    <span>Status</span>
                    <select
                      value={params.get("status") || ""}
                      onChange={(event) =>
                        changeFilter("status", event.target.value)
                      }
                    >
                      <option value="">All statuses</option>
                      {["Pending", "In Process", "Completed"].map((status) => (
                        <option key={status}>{status}</option>
                      ))}
                    </select>
                  </label>
                </div>
              )}
            </form>
            <p className="sidebar-menu-label" hidden={profile}>
              Menu
            </p>
            <nav className="primary-nav" hidden={profile}>
              <Link className="nav-link" to="/documents/index.php">
                <Icon name="record" />
                All records
              </Link>
              <Link className="nav-link" to="/reports/index.php">
                <Icon name="reports" />
                Reports
              </Link>
              <button
                className="nav-link"
                ref={profileTrigger}
                onClick={() => {
                  setProfile(true);
                }}
              >
                <Icon name="building" />
                Barangay info
              </button>
            </nav>
          </div>
          <footer className="sidebar-footer" hidden={profile}>
            <div className="operator-panel">
              <span>SECRETARY</span>
              <strong>{data.user.full_name}</strong>
            </div>
            <form className="sign-out" method="post" action={url("logout.php")}>
              <input type="hidden" name="_token" value={data.csrf} />
              <button>
                <span>Sign out</span>
                <Icon name="exit" />
              </button>
            </form>
          </footer>
        </aside>
        <button
          className={`sidebar-backdrop react-backdrop${open ? " is-visible" : ""}`}
          aria-label="Close menu"
          aria-hidden={!open}
          tabIndex={-1}
          disabled={!open}
          onClick={() => setOpen(false)}
        />
        <main className="main-content" id="main-content">
          <div className="records-content" ref={dashboardRef}>
            <header className="records-header">
              <button
                className="menu-toggle"
                aria-label="Open menu"
                aria-expanded={open}
                aria-controls="app-sidebar"
                onClick={() => {
                  setOpen(true);
                  requestAnimationFrame(() => {
                    const target = profile ? 'select[name="city_code"]' : ".primary-nav a";
                    sidebarRef.current?.querySelector(target)?.focus({ preventScroll: true });
                  });
                }}
              >
                <Icon name="menu" />
              </button>
              <nav className="page-breadcrumb" aria-label="Breadcrumb">
                <svg className="page-breadcrumb__mark" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 3h10l5 5v13H5z" /><path d="M15 3v6h5M8 13h8M8 17h8" /></svg>
                <ol className="page-breadcrumb__trail" role="list">
                  {breadcrumbs.map((item, index) => (
                    <li key={`${item.label}-${index}`}>
                      <span aria-hidden="true">›</span>
                      {index === breadcrumbs.length - 1
                        ? <strong aria-current="page">{item.label}</strong>
                        : <Link to={item.to} reloadDocument={item.to?.startsWith("/documents/view.php")}>{item.label}</Link>}
                    </li>
                  ))}
                </ol>
              </nav>
            </header>
            <div
              className={isRecordsView ? "react-records-page" : "react-page"}
              key={isRecordsView ? "records" : location.pathname}
            >
              <Routes>
                <Route
                  path="/dashboard.php"
                  element={<Records data={data} notify={setNotice} />}
                />
                <Route
                  path="/documents/index.php"
                  element={<Records data={data} list notify={setNotice} />}
                />
                <Route
                  path="/documents/view.php"
                  element={<OriginalRecordPage />}
                />
                <Route
                  path="/documents/edit.php"
                  element={<Record data={data} notify={setNotice} editing />}
                />
                <Route
                  path="/reports/index.php"
                  element={<Reports data={data} />}
                />
                <Route
                  path="*"
                  element={
                    <p>
                      Page not found.{" "}
                      <Link to="/dashboard.php">Return to dashboard</Link>
                    </p>
                  }
                />
              </Routes>
            </div>
          </div>
        </main>
      </div>
      {notice && (
        <div className="react-toast" role="status">
          {notice}
        </div>
      )}
    </>
  );
}

function Auth() {
  const location = useLocation();
  const registrationClosed = new URLSearchParams(location.search).get("notice") === "registration-closed";
  const token = useQuery({
    queryKey: ["auth-token"],
    queryFn: () => request("api.php?auth=1"),
  });
  const [visible, setVisible] = useState(false);
  const [attempted, setAttempted] = useState(false);
  const notice = registrationClosed
    ? "Account creation is disabled. Contact the system administrator for an account."
    : "";
  const save = useMutation({
    mutationFn: async (body) => {
      body.set("_token", token.data.csrf);
      const result = await request("login.php", {
        method: "POST",
        body,
        headers: { "X-BTRACK-React": "1" },
      });
      if (!result.ok)
        throw new Error(result.message || "Check your sign-in details and try again.");
      return result;
    },
  });
  const submit = async (event) => {
    event.preventDefault();
    try {
      await save.mutateAsync(new FormData(event.currentTarget));
      window.location.assign(url("dashboard.php"));
    } catch {
      /* Keep the entered details available for correction. */
    }
  };
  return (
    <main className="login-shell">
      <section className="login-card auth-card" aria-labelledby="auth-title">
        <header className="system-header">
          <div className="brand-lockup">
            <span className="brand-mark">BT</span>
            <span className="brand-name">B-TRACK</span>
          </div>
        </header>
        <div className="login-content">
          <div className="intro">
            <h1 id="auth-title">Sign in to continue</h1>
          </div>
          {notice && <p className="notice notice--warning" role="status">{notice}</p>}
          <ErrorMessage error={token.error || save.error} />
          <form
            className={`login-form${attempted ? " auth-submitted" : ""}`}
            id="login-form"
            key={location.pathname}
            onSubmit={submit}
            onInvalid={() => setAttempted(true)}
          >
            <fieldset disabled={!token.data || save.isPending}>
              <label className="field">
                <span>Username <span className="auth-required">*</span></span>
                <input
                  id="username"
                  name="username"
                  autoComplete="username"
                  required
                  maxLength={50}
                />
              </label>
              <div className="field">
                <label htmlFor="password">Password <span className="auth-required">*</span></label>
                <div className="react-password">
                  <input
                    id="password"
                    name="password"
                    type={visible ? "text" : "password"}
                    autoComplete="current-password"
                    required
                  />
                  <button
                    type="button"
                    aria-label={visible ? "Hide password" : "Show password"}
                    aria-pressed={visible}
                    onClick={() => setVisible(!visible)}
                  >
                    <svg viewBox="0 0 24 24" aria-hidden="true">
                      <path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z" />
                      <circle cx="12" cy="12" r="3" />
                    </svg>
                  </button>
                </div>
              </div>
              <p className="react-auth-link">
                Contact the system administrator to request an account.
              </p>
              <button className="submit-button" type="submit">
                {save.isPending ? "Please wait…" : "Enter system"}
              </button>
            </fieldset>
          </form>
        </div>
      </section>
    </main>
  );
}

const authenticationPage = /\/(login|register)\.php$/.test(
  window.location.pathname,
);

createRoot(document.getElementById("btrack-app")).render(
  <QueryClientProvider client={client}>
    <BrowserRouter basename={base.replace(/\/$/, "") || "/"}>
      {authenticationPage ? <Auth /> : <App />}
    </BrowserRouter>
  </QueryClientProvider>,
);
