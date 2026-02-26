require('dotenv').config({ override: true });
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const webhookRoutes = require('./routes/webhookRoutes');
const adminRoutes = require('./routes/adminRoutes');
const calendarService = require('./services/calendarService');

const app = express();
const PORT = process.env.PORT || 5000;

// Middleware
app.use(helmet());
app.use(cors());
app.use(morgan('dev'));
app.use(express.json());

// Routes
app.use('/api', webhookRoutes);
app.use('/api/ai', require('./routes/ai.routes'));
app.use('/api/admin', adminRoutes);
app.use('/api/whatsapp', require('./routes/whatsapp.routes'));
app.use('/api/whatsapp/webhook', require('./routes/whatsapp.webhook'));
app.use('/api/messenger/webhook', require('./routes/messenger.webhook'));
app.use('/api/chat', require('./routes/chat.routes'));

const path = require('path');

// Serve Static Frontend
app.use(express.static(path.join(__dirname, '../client/build')));

// Catch-all route to serve React index.html
app.get('*', (req, res) => {
    // If the path starts with /api/, it means the endpoint was not found
    if (req.path.startsWith('/api/')) {
        return res.status(404).json({ error: 'API route not found' });
    }
    res.sendFile(path.join(__dirname, '../client/build', 'index.html'));
});

// --- Google Calendar OAuth Routes ---
// Moved logic to controller/route eventually, but keeping here for simplicity of migration for now
app.get('/api/auth/google', (req, res) => {
    const { workspaceId } = req.query;
    const url = calendarService.getAuthUrl(workspaceId);
    res.redirect(url);
});

app.get('/api/auth/google/callback', async (req, res) => {
    const { code, state: workspaceId } = req.query;
    try {
        const tokens = await calendarService.getTokens(code);
        // In prod, save tokens to Supabase for this workspaceId
        console.log(`Saved tokens for ${workspaceId}:`, tokens);
        res.send("تم ربط التقويم بنجاح! يمكنك العودة للوحة التحكم.");
    } catch (error) {
        res.status(500).send("خطأ في ربط التقويم.");
    }
});

// Initialize Services (WhatsApp, Telegram, Scheduler)
const schedulerService = require('./services/schedulerService');
const telegramManager = require('./TelegramManager');
const messengerManager = require('./MessengerManager');

schedulerService.start();
telegramManager.init();
messengerManager.init();

app.listen(PORT, () => {
    console.log(`Server is running on port ${PORT}`);
});
