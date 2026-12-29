#include <sourcemod>
#include <sdktools>

#pragma semicolon 1
#pragma newdecls required

public Plugin myinfo =
{
	name = "Chaddiger beak",
	author = "Bottiger",
	description = "Moves Chaddiger's beak along with his voice lines",
	version = "1.0",
	url = "https://www.skial.com"
};

#define MODEL "models/freak_fortress_2/chaddiger_penguin_v2/chaddiger_penguin.mdl"
#define EVENT_CUSTOM_GESTURE 20	// PLAYERANIMEVENT_CUSTOM_GESTURE

// Each voice line and the animation in the model made from its loudness (scripts/say.json of the model). His death lines have none: he is a ragdoll by then.
static const char Lines[][][] = {
	{ "chad_begin", "ACT_DOD_CROUCHWALK_AIM_BAZOOKA" },
	{ "chad_buildings", "ACT_DOD_CROUCH_AIM_BAZOOKA" },
	{ "chad_hurt", "ACT_DOD_DEPLOY_RIFLE" },
	{ "chad_kill", "ACT_DOD_DEPLOY_TOMMY" },
	{ "chad_killstreak", "ACT_DOD_PRIMARYATTACK_DEPLOYED_RIFLE" },
	{ "chad_lastman", "ACT_DOD_PRIMARYATTACK_PRONE_DEPLOYED_RIFLE" },
	{ "chad_lastman2", "ACT_DOD_PRONEWALK_IDLE_TNT" },
	{ "chad_rage", "ACT_DOD_PRONE_DEPLOY_RIFLE" },
	{ "chad_rage2", "ACT_DOD_PRONE_DEPLOY_TOMMY" },
	{ "chad_stabbed", "ACT_DOD_RELOAD_DEPLOYED_BAR" },
	{ "chad_teleport", "ACT_DOD_RELOAD_DEPLOYED_FG42" },
	{ "chad_victory", "ACT_DOD_RELOAD_FG42" },
};

Handle LookupActivity;
int Activity[sizeof(Lines)] = { -1, ... };
int LastTick[MAXPLAYERS + 1];

public void OnPluginStart()
{
	StartPrepSDKCall(SDKCall_Entity);
	PrepSDKCall_SetSignature(SDKLibrary_Server, "@_ZN14CBaseAnimating14LookupActivityEPKc", 0);
	PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);
	PrepSDKCall_SetReturnInfo(SDKType_PlainOldData, SDKPass_Plain);
	LookupActivity = EndPrepSDKCall();
	if (LookupActivity == null)
		SetFailState("CBaseAnimating::LookupActivity was not found");
	AddNormalSoundHook(OnSound);
}

public void OnMapStart()
{
	for (int i = 0; i < sizeof(Activity); i++)
		Activity[i] = -1;
	for (int i = 0; i < sizeof(LastTick); i++)
		LastTick[i] = 0;
}

public Action OnSound(int clients[MAXPLAYERS], int &numClients, char sample[PLATFORM_MAX_PATH], int &entity, int &channel, float &volume, int &level, int &pitch, int &flags, char soundEntry[PLATFORM_MAX_PATH], int &seed)
{
	int at = StrContains(sample, "chaddiger");
	if (at == -1)
		return Plugin_Continue;
	at += 10;	// the name and a slash of either kind
	for (int i = 0; i < sizeof(Lines); i++)
	{
		int length = strlen(Lines[i][0]);
		if (strncmp(sample[at], Lines[i][0], length) || sample[at + length] != '.')
			continue;
		if (0 < entity <= MaxClients && IsChaddiger(entity))
			Talk(entity, i, clients, numClients);
		else	// played to everyone from no place
		{
			for (int client = 1; client <= MaxClients; client++)
			{
				if (IsClientInGame(client) && IsChaddiger(client))
					Talk(client, i, clients, numClients);
			}
		}
		break;
	}
	return Plugin_Continue;
}

bool IsChaddiger(int client)
{
	char model[PLATFORM_MAX_PATH];
	if (!IsPlayerAlive(client))
		return false;
	GetClientModel(client, model, sizeof(model));
	return StrEqual(model, MODEL);
}

void Talk(int client, int line, const int[] clients, int numClients)
{
	int tick = GetGameTickCount();
	if (LastTick[client] == tick)	// loud lines are sent several times at once
		return;
	LastTick[client] = tick;
	if (Activity[line] == -1)
		Activity[line] = SDKCall(LookupActivity, client, Lines[line][1]);
	if (Activity[line] == -1)
		return;
	TE_Start("PlayerAnimEvent");
	TE_WriteEnt("m_hPlayer", client);
	TE_WriteNum("m_iEvent", EVENT_CUSTOM_GESTURE);
	TE_WriteNum("m_nData", Activity[line]);
	TE_Send(clients, numClients);
}
