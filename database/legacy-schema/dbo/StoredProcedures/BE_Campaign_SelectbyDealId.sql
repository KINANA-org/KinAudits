






CREATE PROCEDURE [dbo].[BE_Campaign_SelectbyDealId]
@dealId bigInt
AS
	SET NOCOUNT ON;
SELECT        campaigns.*
FROM            campaigns
WHERE (dealId = @dealId or @dealId is null)
order by campaignId desc

GO

