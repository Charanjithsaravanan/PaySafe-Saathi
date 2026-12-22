import { useCallback, useEffect, useState } from "react";
import {
  Bar,
  BarChart,
  CartesianGrid,
  Cell,
  Pie,
  PieChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts";

const API_BASE = (import.meta.env.VITE_API_BASE_URL || "http://localhost:8000").replace(/\/$/, "");
const COLORS = ["#176b57", "#d18b26", "#3572a5", "#9d5a91", "#d15f50", "#6a7d48", "#718096"];
const TYPE_LABELS = {
  collect_request: "Collect request",
  kyc_expiry: "KYC expiry",
  prize: "Prize / lottery",
  fake_refund: "Fake refund",
  account_block: "Account block",
  lookalike_link: "Lookalike link",
  other_scam: "Other scam",
};

function number(value) {
  return new Intl.NumberFormat("en-IN").format(value || 0);
}

function timeAgo(value) {
  const seconds = Math.max(0, Math.floor((Date.now() - new Date(value).getTime()) / 1000));
  if (!Number.isFinite(seconds)) return "Recently";
  if (seconds < 60) return `${seconds}s ago`;
  if (seconds < 3600) return `${Math.floor(seconds / 60)}m ago`;
  if (seconds < 86400) return `${Math.floor(seconds / 3600)}h ago`;
  return new Date(value).toLocaleDateString();
}

async function fetchJson(path, signal) {
  const response = await fetch(`${API_BASE}${path}`, { signal });
  if (!response.ok) throw new Error(`API returned ${response.status}`);
  return response.json();
}

function StatCard({ label, value, note }) {
  return (
    <article className="stat-card">
      <span className="stat-label">{label}</span>
      <strong>{number(value)}</strong>
      <span className="stat-note">{note}</span>
    </article>
  );
}

function ChartCard({ title, subtitle, children, className = "" }) {
  return (
    <section className={`chart-card ${className}`}>
      <div className="section-heading">
        <div>
          <h2>{title}</h2>
          <p>{subtitle}</p>
        </div>
      </div>
      {children}
    </section>
  );
}

function App() {
  const [stats, setStats] = useState(null);
  const [blocklist, setBlocklist] = useState([]);
  const [error, setError] = useState("");
  const [lastUpdated, setLastUpdated] = useState(null);

  const refresh = useCallback(async (signal) => {
    try {
      const [nextStats, nextBlocklist] = await Promise.all([
        fetchJson("/stats?limit=12", signal),
        fetchJson("/blocklist", signal),
      ]);
      setStats(nextStats);
      setBlocklist(nextBlocklist.items || []);
      setLastUpdated(new Date());
      setError("");
    } catch (requestError) {
      if (requestError.name !== "AbortError") {
        setError(`Can't reach the report API at ${API_BASE}. Start the backend and retry.`);
      }
    }
  }, []);

  useEffect(() => {
    const controller = new AbortController();
    refresh(controller.signal);
    const timer = window.setInterval(() => refresh(), 10_000);
    return () => {
      controller.abort();
      window.clearInterval(timer);
    };
  }, [refresh]);

  const regions = (stats?.by_region || []).map((item) => ({
    ...item,
    region: item.region.length > 15 ? `${item.region.slice(0, 13)}…` : item.region,
  }));
  const scamTypes = (stats?.by_type || []).map((item) => ({
    ...item,
    name: TYPE_LABELS[item.scam_type] || item.scam_type,
  }));
  const languages = stats?.by_language || [];
  const recent = stats?.recent || [];

  return (
    <main className="dashboard">
      <header className="topbar">
        <a className="brand" href="/" aria-label="PaySafe Saathi dashboard home">
          <span className="brand-mark">PS</span>
          <span>
            <strong>PaySafe Saathi</strong>
            <small>Scam shield · bank view</small>
          </span>
        </a>
        <div className="live-status">
          <span className="live-dot" />
          <span>Live overview</span>
          <button type="button" className="refresh-button" onClick={() => refresh()} aria-label="Refresh dashboard">
            ↻
          </button>
        </div>
      </header>

      <section className="intro">
        <div>
          <p className="eyebrow">ANONYMOUS COMMUNITY SIGNALS</p>
          <h1>Scam activity at a glance</h1>
          <p className="intro-copy">
            Regional trends reported by Saathi users. Message text and personal identifiers are never collected.
          </p>
        </div>
        <div className="updated">Auto-refreshes every 10 seconds{lastUpdated && ` · Updated ${lastUpdated.toLocaleTimeString()}`}</div>
      </section>

      {error && (
        <div className="error-banner" role="alert">
          <span>{error}</span>
          <button type="button" onClick={() => refresh()}>Retry</button>
        </div>
      )}

      <section className="stats-grid" aria-label="Summary statistics">
        <StatCard label="Scams blocked" value={stats?.total_blocked} note="Across all reporting regions" />
        <StatCard label="Regions reporting" value={stats?.by_region?.length} note="Aggregated location totals" />
        <StatCard label="Scam categories" value={stats?.by_type?.length} note="Tracked scam patterns" />
        <StatCard label="Blocklist indicators" value={blocklist.length} note="Domains and known indicators" />
      </section>

      <section className="charts-grid">
        <ChartCard title="Scams blocked by region" subtitle="Reported cases by region" className="wide-chart">
          <div className="chart-area">
            {regions.length ? (
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={regions} margin={{ top: 10, right: 12, left: 0, bottom: 30 }}>
                  <CartesianGrid stroke="#e8ece8" vertical={false} />
                  <XAxis dataKey="region" tickLine={false} axisLine={false} angle={-20} textAnchor="end" interval={0} />
                  <YAxis tickLine={false} axisLine={false} />
                  <Tooltip formatter={(value) => [number(value), "Blocked"]} />
                  <Bar dataKey="count" fill="#176b57" radius={[7, 7, 0, 0]} maxBarSize={48} />
                </BarChart>
              </ResponsiveContainer>
            ) : <EmptyState loading={!stats} />}
          </div>
        </ChartCard>

        <ChartCard title="Scam types" subtitle="Share by detected category">
          <div className="chart-area donut-area">
            {scamTypes.length ? (
              <>
                <ResponsiveContainer width="100%" height="100%">
                  <PieChart>
                    <Pie data={scamTypes} dataKey="count" nameKey="name" innerRadius={58} outerRadius={88} paddingAngle={3}>
                      {scamTypes.map((entry, index) => <Cell key={entry.scam_type} fill={COLORS[index % COLORS.length]} />)}
                    </Pie>
                    <Tooltip formatter={(value) => [number(value), "Reports"]} />
                  </PieChart>
                </ResponsiveContainer>
                <div className="donut-total">{number(stats?.total_blocked)}<small>blocked</small></div>
              </>
            ) : <EmptyState loading={!stats} />}
          </div>
          <div className="legend-list">
            {scamTypes.map((item, index) => (
              <div className="legend-item" key={item.scam_type}>
                <span className="legend-dot" style={{ backgroundColor: COLORS[index % COLORS.length] }} />
                <span>{item.name}</span><strong>{number(item.count)}</strong>
              </div>
            ))}
          </div>
        </ChartCard>

        <ChartCard title="Language split" subtitle="Reports by user language">
          <div className="language-list">
            {languages.map((item, index) => {
              const percent = stats?.total_blocked ? (item.count / stats.total_blocked) * 100 : 0;
              return (
                <div className="language-item" key={item.language}>
                  <div className="language-label"><span>{item.language}</span><strong>{number(item.count)}</strong></div>
                  <div className="progress-track">
                    <span style={{ width: `${percent}%`, backgroundColor: COLORS[index % COLORS.length] }} />
                  </div>
                </div>
              );
            })}
            {!languages.length && <EmptyState loading={!stats} />}
          </div>
        </ChartCard>

        <ChartCard title="Recent anonymous reports" subtitle="Latest category counts · refreshes every 10 seconds" className="feed-card">
          <div className="feed-list">
            {recent.map((item) => (
              <article className="feed-item" key={item.id}>
                <span className="feed-icon">!</span>
                <div className="feed-copy">
                  <strong>{TYPE_LABELS[item.scam_type] || item.scam_type}</strong>
                  <span>{item.region} · {item.language}</span>
                </div>
                <div className="feed-count"><strong>+{number(item.count)}</strong><small>{timeAgo(item.created_at)}</small></div>
              </article>
            ))}
            {!recent.length && <EmptyState loading={!stats} />}
          </div>
        </ChartCard>
      </section>

      <footer>
        <span>Privacy by design: aggregate region, category, language and count only.</span>
        <span>API: {API_BASE}</span>
      </footer>
    </main>
  );
}

function EmptyState({ loading }) {
  return <div className="empty-state">{loading ? "Loading reports…" : "No report data yet."}</div>;
}

export default App;
