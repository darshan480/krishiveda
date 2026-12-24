# KRISHIVEDA – Final Navigation Architecture

## 5-Tab Bottom Navigation (`MainShellScreen`)
1. **Home** — Profile Header, Illustrated Weather Card (`View Forecast`), **Farm Essentials** (strictly 6 cards: `Agri Equipment`, `Crop Disease`, `My Crop`, `Waste to Value`, `Smart Irrigation`, `Government Schemes`).
2. **My Farm** — Digital Farm Profile, Farms & Plots, Soil & Water, Daily Tasks & Worker Assignments.
3. **Community** — Farmer Community Feed, Ask a Question, Discussions, Expert Assistance, My Posts.
4. **Market** — Agricultural Produce, Buyer Requirements, Live Mandi Prices, Cold Storage Finder, Worker Hiring, My Transactions.
5. **More** — My Profile, Manage Roles, Knowledge Hub, Finance and Loans, Sustainability Dashboard, AI Agent Activity, Cloud Synchronization, Settings, Help and Support, About KRISHIVEDA, Logout.

## Global Floating Assistant
- **Floating KRISHI AI** (`FloatingKrishiAiButton`) sits at the bottom-right above the navigation bar across all 5 tabs and opens `KrishiAiTab`.
- Verified by `AppFeatureRegistry.findDuplicateFeatureIds() == []`.
