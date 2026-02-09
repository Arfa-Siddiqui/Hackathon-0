---
name: invoice-generator
description: Use when need to create, calculate or send an invoice. Use for clients asking for billing, payment follow-up, or monthly recurring.
---

# Invoice Generation Skill

## Rules from Company_Handbook
- Always use rates from /Accounting/Rates.md
- Add 17% GST if client in Pakistan
- Currency: PKR for local, USD for international
- Never send without human approval if > PKR 50,000

## Step-by-step Process
1. Read client name, amount, description from Needs_Action file
2. Calculate total (amount + tax)
3. Create markdown table invoice
4. If PDF needed: Suggest using pandoc or browser-mcp to convert
5. Draft email with attachment
6. Write to Pending_Approval/EMAIL_invoice_*.md
7. Output file path

## Example Output
**Invoice #INV-2026-02-001**
Client: XYZ Solutions
Amount: PKR 85,000
GST: PKR 14,450
Total: PKR 99,450
Due: 15 Feb 2026
