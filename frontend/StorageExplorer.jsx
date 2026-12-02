import React from "react";
import { Link } from "react-router";

export const quantity = (count, noun) => `${Number(count)} ${noun}${Number(count) === 1 ? "" : "s"}`;
export const cabinetLabel = (cabinet = "") => cabinet.replace(/^Cabinet\s+0*(\d+)$/i, (_, number) => `Cabinet ${Number(number)}`);
export const storageLocationLabel = (location = "") => location.replace(/\bCabinet\s+0*(\d+)\b/gi, (_, number) => `Cabinet ${Number(number)}`);
const visibleFolders = (data, params) => {
  const filtered = ["search", "year", "status", "category"].some((key) => params.get(key));
  return data.locations.filter((folder) => !filtered || Number(folder.matching_count) > 0);
};
export function storageLevelSummary(data, params) {
  const cabinet = params.get("cabinet");
  const folders = visibleFolders(data, params).filter((folder) => !cabinet || folder.cabinet === cabinet);
  if (!cabinet) return quantity(new Set(folders.map((folder) => folder.cabinet)).size, "cabinet");
  return quantity(folders.length, "folder");
}

export function storageHref(params, selection = {}) {
  const next = new URLSearchParams(params);
  ["cabinet", "drawer", "folder_id", "page", "id", "from", "add"].forEach((key) => next.delete(key));
  Object.entries(selection).forEach(([key, value]) => next.set(key, String(value)));
  return `/documents/index.php${next.size ? `?${next}` : ""}`;
}

function DirectoryMark({ drawer = false }) {
  return <svg className="storage-directory-mark" viewBox="0 0 48 48" fill="none" stroke="currentColor" strokeWidth="1.5" aria-hidden="true">
    <rect x="9" y={drawer ? "17" : "5"} width="30" height={drawer ? "20" : "38"} rx="2" />
    {!drawer && <><path d="M9 18h30M9 30h30" /><path d="M21 11h6M21 24h6M21 36h6" /></>}
    {drawer && <path d="M9 23h30M20 29h8" />}
  </svg>;
}

export function StorageHeading({ title, description, back, backLabel, children }) {
  return <section className="folder-contents-heading" aria-label="Storage navigation">
    <div className="storage-heading-main">
      {back && <Link className="storage-back" to={back} aria-label={backLabel} title={backLabel}>
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.75" aria-hidden="true"><path d="m14 6-6 6 6 6M8 12h12" /></svg>
      </Link>}
      <div><h2>{title}</h2>{description && <p>{description}</p>}</div>
    </div>
    {children}
  </section>;
}

function DirectoryEntry({ to, name, description, contents, documents, drawer }) {
  return <Link className="storage-directory-item" to={to}>
    <DirectoryMark drawer={drawer} />
    <span className="storage-entry-name"><strong>{name}</strong>{description && <span>{description}</span>}</span>
    <span className="storage-entry-metadata">{contents}</span>
    <span className="storage-entry-count">{quantity(documents, "document")}</span>
    <svg className="storage-entry-chevron" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.75" aria-hidden="true"><path d="m9 6 6 6-6 6" /></svg>
  </Link>;
}

export function StorageExplorer({ data, params }) {
  const folders = visibleFolders(data, params);
  const cabinets = [...new Set(folders.map((folder) => folder.cabinet))]
    .sort((a, b) => a.localeCompare(b, undefined, { numeric: true }));
  const selectedCabinet = params.get("cabinet");
  const selectedDrawer = params.get("drawer");
  if (!cabinets.length && !selectedCabinet) return <div className="list-state"><h3>No matching folders</h3><p>Clear the search filters to see your storage cabinets.</p></div>;
  if (!selectedCabinet) return <>
    <StorageHeading title="Cabinets" description="Choose a cabinet to browse its drawers." />
    <section className="storage-directory-grid" aria-label="Storage cabinets">
    {cabinets.map((cabinet) => {
      const cabinetFolders = folders.filter((folder) => folder.cabinet === cabinet);
      const number = Number(cabinet.match(/\d+/)?.[0]);
      const type = data.types.find((type) => Number(type.type_id) === 400 + number);
      const drawerCount = new Set(cabinetFolders.map((folder) => folder.drawer)).size;
      return <DirectoryEntry key={cabinet} to={storageHref(params, { cabinet })} name={cabinetLabel(cabinet)}
        description={type?.label || "Paper storage"}
        contents={`${quantity(drawerCount, "drawer")} · ${quantity(cabinetFolders.length, "folder")}`}
        documents={cabinetFolders.reduce((total, folder) => total + Number(folder.document_count), 0)} />;
    })}
    </section>
  </>;
  const cabinetFolders = folders.filter((folder) => folder.cabinet === selectedCabinet);
  const drawers = [...new Set(cabinetFolders.map((folder) => folder.drawer))]
    .sort((a, b) => a.localeCompare(b, undefined, { numeric: true }));
  return <>
    <StorageHeading title={cabinetLabel(selectedCabinet)}
      description="Choose a folder from its drawer to see its documents."
      back={storageHref(params)} backLabel="Back to cabinets" />
    <div className="storage-drawers">
      {drawers.map((drawer) => <section className="storage-drawer-section" key={drawer} aria-label={drawer}>
        <h3>{drawer}</h3>
        <div className="storage-directory-grid storage-folder-grid">
          {cabinetFolders.filter((folder) => folder.drawer === drawer).map((folder) => <div className="storage-folder-group" key={folder.location_id}>
            <Link className="document-folder storage-folder" to={storageHref(params, { cabinet: selectedCabinet, drawer, folder_id: folder.location_id })}
              aria-label={`Open ${drawer}, ${folder.folder}, ${quantity(folder.document_count, "document")}`}><h4>{folder.folder}</h4></Link>
            <div className="storage-folder-context"><span>{folder.committee_name || "Committee not set"}</span><span>{quantity(folder.document_count, "document")}</span></div>
          </div>)}
        </div>
      </section>)}
    </div>
    {!drawers.length && <div className="list-state"><h3>No matching storage locations</h3><p>Go back or clear the search filters to find another folder.</p></div>}
  </>;
}
