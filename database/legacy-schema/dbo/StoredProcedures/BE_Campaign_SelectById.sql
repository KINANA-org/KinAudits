






CREATE PROCEDURE [dbo].[BE_Campaign_SelectById]
@campaignId bigiNt
AS
	SET NOCOUNT ON;
SELECT        campaigns.*,d.dealName,d.dealNameEN
FROM            campaigns
inner join deals as d
on d.dealId = campaigns.dealId
WHERE campaigns.campaignId = @campaignID

GO

