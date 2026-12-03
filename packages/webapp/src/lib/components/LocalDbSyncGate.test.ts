import { cleanup, render, screen, waitFor } from "@testing-library/svelte";
import { tick } from "svelte";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import LocalDbSyncGate from "./LocalDbSyncGate.svelte";
import {
  resetLocalDbStatus,
  updateNetworkStatus,
} from "$lib/stores/localDbStatus";

vi.mock("@rainlanguage/ui-components", async (importOriginal) => {
  const original =
    await importOriginal<typeof import("@rainlanguage/ui-components")>();
  return {
    ...original,
    getNetworkName: (chainId: number) =>
      chainId === 1 ? "Ethereum" : "Robinhood",
    useRaindexClient: () => ({
      getAllNetworks: () => ({ value: new Map() }),
    }),
  };
});

describe("LocalDbSyncGate", () => {
  beforeEach(() => resetLocalDbStatus());
  afterEach(() => cleanup());

  it("keeps the page free of sync notices and dispatches completion when a sync finishes", async () => {
    updateNetworkStatus({
      chainId: 1,
      status: "active",
      schedulerState: "leader",
    });

    const { component } = render(LocalDbSyncGate, { nonBlocking: true });
    const syncComplete = vi.fn();
    component.$on("synccomplete", syncComplete);

    updateNetworkStatus({
      chainId: 2020,
      status: "syncing",
      schedulerState: "leader",
    });

    await tick();
    expect(screen.queryByTestId("local-db-syncing-notice")).toBeNull();

    updateNetworkStatus({
      chainId: 2020,
      status: "active",
      schedulerState: "leader",
    });

    await waitFor(() => expect(syncComplete).toHaveBeenCalledOnce());
  });

  it("does not show an in-page notice when a network fails after the initial sync", async () => {
    updateNetworkStatus({
      chainId: 1,
      status: "active",
      schedulerState: "leader",
    });
    render(LocalDbSyncGate, { nonBlocking: true });

    updateNetworkStatus({
      chainId: 2020,
      status: "failure",
      schedulerState: "leader",
      error: "sync failed",
    });

    await tick();
    expect(screen.queryByTestId("local-db-sync-failure-notice")).toBeNull();
  });
});
