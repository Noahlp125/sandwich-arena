"use client";

import { useState } from "react";
import { useConnect, useConnection, useConnectors, useDisconnect, useSwitchChain } from "wagmi";
import { sepolia } from "wagmi/chains";
import { shortAddress } from "@/lib/duel";

export function WalletButton() {
  const [open, setOpen] = useState(false);
  const { address, chainId, isConnected } = useConnection();
  const connectors = useConnectors();
  const connect = useConnect();
  const disconnect = useDisconnect();
  const switchChain = useSwitchChain();

  if (isConnected && chainId !== sepolia.id) {
    return (
      <button
        type="button"
        className="button button-light button-small"
        onClick={() => switchChain.mutate({ chainId: sepolia.id })}
      >
        Cambiar a Sepolia
      </button>
    );
  }

  return (
    <div className="wallet" onKeyDown={(e) => e.key === "Escape" && setOpen(false)}>
      <button
        type="button"
        aria-expanded={open}
        className={`button button-small ${isConnected ? "button-glass" : "button-light"}`}
        onClick={() => setOpen(!open)}
      >
        {address ? shortAddress(address) : "Conectar wallet"}
      </button>

      {open && (
        <div className="wallet-menu">
          {isConnected && (
            <button type="button" onClick={() => { disconnect.mutate(); setOpen(false); }}>Desconectar</button>
          )}
          {!isConnected && connectors.map((connector) => (
            <button
              key={connector.uid}
              type="button"
              onClick={() => connect.mutate({ connector, chainId: sepolia.id }, { onSuccess: () => setOpen(false) })}
            >
              {connector.name}
            </button>
          ))}
          {!isConnected && connectors.length === 0 && (
            <p>
              No encuentro ninguna wallet. Instala <a href="https://rabby.io" target="_blank" rel="noreferrer">Rabby</a> en
              el ordenador o, en el móvil, abre esta web desde el navegador de tu wallet.
            </p>
          )}
          {connect.isError && !isConnected && <p role="alert">No se ha podido conectar. Inténtalo otra vez.</p>}
        </div>
      )}
    </div>
  );
}