CREATE TABLE document (
    id UUID PRIMARY KEY,
    name VARCHAR(160) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE passage (
    document_id UUID REFERENCES document ON DELETE CASCADE,
    position INTEGER NOT NULL,
    body TEXT NOT NULL,
    embedding VECTOR,
    embedding_model TEXT,
    PRIMARY KEY (document_id, position)
);
CREATE TABLE workflow (
    id UUID PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    version INTEGER NOT NULL,
    definition JSONB NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (name, version)
);
CREATE TABLE execution (
    id UUID PRIMARY KEY,
    conversation_id UUID NOT NULL,
    workflow_id UUID REFERENCES workflow,
    model TEXT NOT NULL,
    question TEXT NOT NULL,
    answer TEXT,
    evidence JSONB NOT NULL DEFAULT '[]',
    steps JSONB NOT NULL DEFAULT '[]',
    state TEXT NOT NULL CHECK (state IN ('RUNNING','SUCCEEDED','FAILED','INTERRUPTED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    finished_at TIMESTAMPTZ
);
CREATE INDEX execution_created ON execution (created_at DESC);
CREATE INDEX conversation_history ON execution (conversation_id, created_at DESC);
CREATE UNIQUE INDEX active_conversation ON execution (conversation_id) WHERE state = 'RUNNING';
