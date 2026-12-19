



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_PackUse_NameEN_ById]
	-- Add the parameters for the stored procedure here
@packuseId		int
AS
BEGIN

SELECT       *
FROM            packUses
WHERE        (packUseId = @packuseId)

END

GO

