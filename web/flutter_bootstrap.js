{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load();

if ("serviceWorker" in navigator) {
  const worker = new URL("taskroom_sw.js", document.baseURI);
  const updateOfflineStatus = () => {
    if (navigator.serviceWorker.controller?.scriptURL === worker.href) {
      document.documentElement.dataset.offlineReady = "true";
    }
  };
  updateOfflineStatus();
  navigator.serviceWorker.addEventListener("controllerchange", updateOfflineStatus);
  navigator.serviceWorker.register(worker, { updateViaCache: "none" })
    .then(updateOfflineStatus)
    .catch((error) => console.warn("Taskroom offline cache is unavailable.", error));
}
