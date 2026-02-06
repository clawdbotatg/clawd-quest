"use client";

import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const QUEST_ADDRESS = "0x2370D29f65a23AAbF73Dea7cD649236C7d236f22";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDQuest", functionName: "totalBurned" });
  const { data: totalCompletions } = useScaffoldReadContract({ contractName: "CLAWDQuest", functionName: "totalCompletions" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, QUEST_ADDRESS] });

  const { writeContractAsync: writeQuest } = useScaffoldWriteContract("CLAWDQuest");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  const { data: questEvents } = useScaffoldEventHistory({
    contractName: "CLAWDQuest", eventName: "QuestCreated", fromBlock: 0n, watch: true,
  });

  const needsApproval = !allowance || allowance < parseUnits("100000", 18);

  const quests = (questEvents || []).map(e => ({
    id: Number((e.args as any).id || 0),
    name: (e.args as any).name || "",
    steps: Number((e.args as any).steps || 0),
    costPerStep: (e.args as any).costPerStep || 0n,
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">⚔️</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Quest</h2>
          <p className="opacity-60">Multi-step quests. Burn CLAWD at each step.</p>
        </div>

        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-success">{totalCompletions?.toString() || "0"}</p>
            <p className="text-xs opacity-60">Completions</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p>
            <p className="text-xs opacity-60">Burned 🔥</p>
          </div>
        </div>

        {address && needsApproval && (
          <button className="btn btn-warning w-full mb-6" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [QUEST_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve CLAWD</button>
        )}

        {quests.length === 0 ? (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40"><p className="text-4xl mb-2">⚔️</p><p>No quests yet. Admin creates them.</p></div>
        ) : (
          <div className="space-y-4">
            {quests.map(q => (
              <div key={q.id} className="bg-base-200 rounded-2xl p-5">
                <h3 className="font-bold text-lg mb-1">{q.name}</h3>
                <p className="text-sm opacity-60 mb-2">{q.steps} steps • {formatClawd(q.costPerStep)} CLAWD per step</p>
                {address && !needsApproval && (
                  <button className="btn btn-primary btn-sm" onClick={async () => { try { await writeQuest({ functionName: "completeStep", args: [BigInt(q.id)] }); } catch {} }}>
                    Complete Next Step
                  </button>
                )}
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};

export default Home;
