






CREATE PROCEDURE [dbo].[BE_Campaign_SelectAll]
AS
	SET NOCOUNT ON;
SELECT        campaigns.*
FROM            campaigns
order by campaignId desc

GO

